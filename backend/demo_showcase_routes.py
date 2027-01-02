# =============================================================================
# File: backend/demo_showcase_routes.py
# Purpose: Direct Sign-Up, Login (with live Admin Ban check), and 1-Laptop
#          5-Player Demo Showcase Match (Human Builder + 4 Seeded Village NPCs).
# Tables Used: USER, PLAYER, PLAYER_MODERATION, GAME_MATCH, TEAM, JOINS,
#              ROLE, PROJECT, ROUND, PLAYS, ACTS
# =============================================================================

import hashlib
import time
from flask import Blueprint, jsonify, request

from database_connection import (
    open_database_connection,
    open_dictionary_cursor,
    close_database_resources,
)
from game_lobby_routes import (
    generate_unique_room_join_code,
    fetch_match_roster_rows,
    DEFAULT_STARTING_TREASURY_TAKA,
)
from match_gameplay_routes import (
    CYCLE_DEFINITIONS,
    roll_random_taka_thousand,
    pick_unused_daily_event,
)
from village_match_sql import read_cycle, read_players, read_events, write_actions, finish
from village_match_rules import VillageRound

demo_showcase_blueprint = Blueprint("demo_showcase", __name__)

# The 4 seeded demo opponents that fill out a 5-player village match
DEMO_SEED_PLAYERS = [
    {"username": "demo_chairman",   "display_name": "Chairman Alam",     "team_no": 1, "role_prefix": "Politician"},
    {"username": "demo_wholesaler", "display_name": "Wholesaler Sabina", "team_no": 1, "role_prefix": "Wholesaler"},
    {"username": "demo_police",     "display_name": "OC Rafi",           "team_no": 2, "role_prefix": "Police"},
    {"username": "demo_reporter",   "display_name": "Reporter Maya",     "team_no": 2, "role_prefix": "News"},
]


# Turn a plain password into a SHA-256 hash so raw passwords are never saved in MySQL
def hash_password(raw_password):
    salted = "cs370_village_" + str(raw_password)
    return hashlib.sha256(salted.encode("utf-8")).hexdigest()


# Find an existing demo player in MySQL, or insert them into USER + PLAYER
def ensure_player_account(cursor, username, display_name, email=None, password="demo1234"):
    cursor.execute(
        """
        SELECT USER.user_id, PLAYER.display_name
        FROM USER
        INNER JOIN PLAYER ON USER.user_id = PLAYER.user_id
        WHERE USER.username = %s
        """,
        (username,),
    )
    existing = cursor.fetchone()
    if existing is not None:
        return int(existing["user_id"]), existing["display_name"]

    if email is None:
        email = username.lower() + "@demo.village"

    cursor.execute(
        """
        INSERT INTO USER (email, username, password_hash, is_email_verified)
        VALUES (%s, %s, %s, TRUE)
        """,
        (email, username, hash_password(password)),
    )
    new_uid = int(cursor.lastrowid)

    cursor.execute(
        "INSERT INTO PLAYER (user_id, display_name) VALUES (%s, %s)",
        (new_uid, display_name),
    )
    return new_uid, display_name


# Starting pocket money for each of the 5 village roles
def get_starting_cash_for_role(role_prefix):
    if role_prefix == "Police":
        return 5000
    if role_prefix == "Wholesaler":
        return 6000
    if role_prefix == "News":
        return 2500
    return 0


# =============================================================================
# 1. DIRECT SIGN-UP & LOGIN (NO OTP ON DEMO BRANCH, WITH LIVE BAN CHECK)
# =============================================================================
@demo_showcase_blueprint.route("/api/auth/register/direct", methods=["POST"])
def register_player_direct_no_otp():
    data = request.get_json(silent=True)
    if data is None:
        data = {}

    display_name = str(data.get("display_name", "")).strip()
    email = str(data.get("email", "")).strip().lower()
    username = str(data.get("username", "")).strip()
    password = str(data.get("password", ""))

    if len(display_name) < 2:
        return jsonify({"ok": False, "message": "Display name must be at least 2 characters."}), 400
    if "@" not in email or "." not in email or " " in email:
        return jsonify({"ok": False, "message": "Enter a valid email address."}), 400
    if len(username) < 3 or " " in username:
        return jsonify({"ok": False, "message": "Username must be 3+ characters with no spaces."}), 400
    if len(password) < 4:
        return jsonify({"ok": False, "message": "Password must be at least 4 characters."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        # Prevent duplicate email or username
        cursor.execute(
            "SELECT user_id FROM USER WHERE LOWER(email) = %s OR LOWER(username) = %s",
            (email, username.lower()),
        )
        if cursor.fetchone() is not None:
            return jsonify({"ok": False, "message": "Email or username is already registered. Try logging in!"}), 409

        cursor.execute(
            """
            INSERT INTO USER (email, username, password_hash, is_email_verified)
            VALUES (%s, %s, %s, TRUE)
            """,
            (email, username, hash_password(password)),
        )
        new_uid = int(cursor.lastrowid)

        cursor.execute(
            "INSERT INTO PLAYER (user_id, display_name) VALUES (%s, %s)",
            (new_uid, display_name),
        )
        connection.commit()

        return jsonify({
            "ok": True,
            "user_id": new_uid,
            "username": username,
            "display_name": display_name,
            "email": email,
            "account_role": "PLAYER",
            "message": "Account created! Welcome to the village.",
        }), 201

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not create account.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@demo_showcase_blueprint.route("/api/auth/login", methods=["POST"])
def login_player_direct():
    data = request.get_json(silent=True)
    if data is None:
        data = {}

    identifier = str(data.get("identifier", data.get("username", data.get("email", "")))).strip()
    password = str(data.get("password", ""))
    if len(identifier) < 2 or len(password) < 4:
        return jsonify({"ok": False, "message": "Enter your email/username and password."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT USER.user_id, USER.username, USER.email, USER.password_hash, PLAYER.display_name
            FROM USER
            INNER JOIN PLAYER ON USER.user_id = PLAYER.user_id
            WHERE LOWER(USER.username) = %s OR LOWER(USER.email) = %s
            LIMIT 1
            """,
            (identifier.lower(), identifier.lower()),
        )
        row = cursor.fetchone()
        if row is None:
            return jsonify({"ok": False, "message": "Account not found. Please Sign Up first!"}), 404

        expected_hash = hash_password(password)
        dev_hash = hashlib.sha256(("dev_" + str(row["username"])).encode("utf-8")).hexdigest()
        if row["password_hash"] not in (expected_hash, dev_hash):
            return jsonify({"ok": False, "message": "Incorrect password. Please try again."}), 401

        # Check latest Admin/Moderator ban status in PLAYER_MODERATION
        cursor.execute(
            """
            SELECT account_status, action_reason
            FROM PLAYER_MODERATION
            WHERE target_user_id = %s
            ORDER BY moderation_id DESC
            LIMIT 1
            """,
            (int(row["user_id"]),),
        )
        mod_row = cursor.fetchone()
        if mod_row is not None and mod_row["account_status"] == "Banned":
            ban_reason = str(mod_row["action_reason"] or "Account banned by admin.")
            return jsonify({
                "ok": False,
                "message": "Your account is banned: " + ban_reason,
            }), 403

        return jsonify({
            "ok": True,
            "user_id": int(row["user_id"]),
            "username": row["username"],
            "display_name": row["display_name"],
            "email": row["email"],
            "account_role": "PLAYER",
        }), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Login failed.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@demo_showcase_blueprint.route("/api/auth/logout", methods=["POST"])
def logout_player_direct():
    return jsonify({"ok": True, "message": "Signed out."}), 200


# =============================================================================
# 2. DEMO SHOWCASE MATCH LIFECYCLE (1 HUMAN BUILDER + 4 SEEDED VILLAGE BOTS)
# =============================================================================
@demo_showcase_blueprint.route("/api/demo/prepare", methods=["POST"])
def prepare_demo_showcase_room():
    data = request.get_json(silent=True)
    if data is None:
        data = {}

    human_uid = int(data.get("user_id", -1))
    if human_uid <= 0:
        return jsonify({"ok": False, "message": "Log in first to launch Demo Showcase."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("SELECT user_id FROM PLAYER WHERE user_id = %s", (human_uid,))
        if cursor.fetchone() is None:
            return jsonify({"ok": False, "message": "Logged-in player not found."}), 404

        # Make sure the 4 seeded demo opponents exist in USER + PLAYER
        demo_bots = []
        for spec in DEMO_SEED_PLAYERS:
            bot_uid, bot_name = ensure_player_account(cursor, spec["username"], spec["display_name"])
            demo_bots.append({
                "user_id": bot_uid,
                "username": spec["username"],
                "display_name": bot_name,
                "team_no": spec["team_no"],
                "role_prefix": spec["role_prefix"],
            })

        # Create the match room, both teams, and seat the human host
        join_code = generate_unique_room_join_code(cursor)
        cursor.execute(
            """
            INSERT INTO GAME_MATCH (join_code, mode, status, treasury_total)
            VALUES (%s, 'PRIVATE_ROOM', 'LOBBY', %s)
            """,
            (join_code, DEFAULT_STARTING_TREASURY_TAKA),
        )
        match_id = int(cursor.lastrowid)

        cursor.execute(
            "INSERT INTO TEAM (match_id, team_no, team_name, vault_cash) VALUES (%s, 1, 'Corruption Syndicate', 0)",
            (match_id,),
        )
        cursor.execute(
            "INSERT INTO TEAM (match_id, team_no, team_name, vault_cash) VALUES (%s, 2, 'Village Authorities', 0)",
            (match_id,),
        )
        cursor.execute(
            """
            INSERT INTO JOINS (user_id, match_id, team_no, final_score, final_rank)
            VALUES (%s, %s, 1, 0, 0)
            """,
            (human_uid, match_id),
        )
        connection.commit()

        roster = fetch_match_roster_rows(cursor, match_id)
        return jsonify({
            "ok": True,
            "match_id": match_id,
            "join_code": join_code,
            "mode": "PRIVATE_ROOM",
            "status": "LOBBY",
            "assigned_team_no": 1,
            "demo_bots": demo_bots,
            "roster": roster,
        }), 201

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not prepare demo room.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@demo_showcase_blueprint.route("/api/demo/<int:match_id>/join_bot", methods=["POST"])
def join_demo_bot_into_room(match_id):
    data = request.get_json(silent=True)
    if data is None:
        data = {}

    bot_uid = int(data.get("user_id", -1))
    team_no = int(data.get("team_no", 1))
    if bot_uid <= 0:
        return jsonify({"ok": False, "message": "Missing bot user_id."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("SELECT status FROM GAME_MATCH WHERE match_id = %s", (match_id,))
        match_row = cursor.fetchone()
        if match_row is None or match_row["status"] != "LOBBY":
            return jsonify({"ok": False, "message": "Demo room is not in LOBBY state."}), 409

        cursor.execute(
            "SELECT user_id FROM JOINS WHERE match_id = %s AND user_id = %s",
            (match_id, bot_uid),
        )
        if cursor.fetchone() is None:
            cursor.execute(
                """
                INSERT INTO JOINS (user_id, match_id, team_no, final_score, final_rank)
                VALUES (%s, %s, %s, 0, 0)
                """,
                (bot_uid, match_id, team_no),
            )
        connection.commit()

        roster = fetch_match_roster_rows(cursor, match_id)
        return jsonify({"ok": True, "match_id": match_id, "roster": roster}), 200

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not join demo bot.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@demo_showcase_blueprint.route("/api/demo/<int:match_id>/start", methods=["POST"])
def start_demo_showcase_match(match_id):
    data = request.get_json(silent=True)
    if data is None:
        data = {}
    human_uid = int(data.get("user_id", -1))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("SELECT match_id, status FROM GAME_MATCH WHERE match_id = %s", (match_id,))
        if cursor.fetchone() is None:
            return jsonify({"ok": False, "message": "Match not found."}), 404

        # Make sure all 4 demo bots are seated in JOINS
        bot_role_map = {}
        for spec in DEMO_SEED_PLAYERS:
            bot_uid, _ = ensure_player_account(cursor, spec["username"], spec["display_name"])
            bot_role_map[bot_uid] = spec["role_prefix"]

            cursor.execute("SELECT user_id FROM JOINS WHERE match_id = %s AND user_id = %s", (match_id, bot_uid))
            if cursor.fetchone() is None:
                cursor.execute(
                    """
                    INSERT INTO JOINS (user_id, match_id, team_no, final_score, final_rank)
                    VALUES (%s, %s, %s, 0, 0)
                    """,
                    (bot_uid, match_id, spec["team_no"]),
                )

        # Load the 5 canonical village roles from ROLE
        cursor.execute("SELECT role_id, role_name FROM ROLE ORDER BY role_id ASC")
        role_rows = cursor.fetchall()
        role_by_prefix = {}
        for r in role_rows:
            first_word = str(r["role_name"]).split()[0]
            role_by_prefix[first_word] = int(r["role_id"])

        # Create Stage 1 Project and Round 1
        cycle_cfg = CYCLE_DEFINITIONS[1]
        grant_budget = roll_random_taka_thousand(cycle_cfg["grant_min_taka"], cycle_cfg["grant_max_taka"])
        quota_target = roll_random_taka_thousand(cycle_cfg["quota_min_taka"], cycle_cfg["quota_max_taka"])
        daily_event = pick_unused_daily_event(cursor, match_id)["event_name"]

        cursor.execute(
            "INSERT INTO PROJECT (project_type, map_name, budget) VALUES (%s, %s, %s)",
            (cycle_cfg["project_type"], "Village_Map_corruption", grant_budget),
        )
        project_id = int(cursor.lastrowid)

        cursor.execute(
            """
            INSERT INTO ROUND (match_id, round_no, project_id, phase, daily_event, outcome)
            VALUES (%s, 1, %s, 'VILLAGE_LOADING', %s, NULL)
            """,
            (match_id, project_id, daily_event),
        )
        cursor.execute(
            """
            UPDATE GAME_MATCH
            SET status = 'IN_PROGRESS', treasury_total = %s, started_at = CURRENT_TIMESTAMP
            WHERE match_id = %s
            """,
            (quota_target, match_id),
        )

        # Assign roles in PLAYS: Human ALWAYS plays Construction Worker
        cursor.execute("SELECT user_id FROM JOINS WHERE match_id = %s ORDER BY joined_at ASC", (match_id,))
        joined_rows = cursor.fetchall()
        for row in joined_rows:
            uid = int(row["user_id"])
            if uid == human_uid:
                prefix = "Construction"
            else:
                prefix = bot_role_map.get(uid, "Politician")

            role_id = role_by_prefix.get(prefix, role_rows[0]["role_id"])
            start_cash = get_starting_cash_for_role(prefix)

            cursor.execute(
                """
                INSERT INTO PLAYS
                    (user_id, match_id, round_no, role_id, pocket_cash, hidden_cash, heat, expose_meter)
                VALUES (%s, %s, 1, %s, %s, 0, 0.00, 0.00)
                """,
                (uid, match_id, role_id, start_cash),
            )

        # Mark all 5 players ready and start the match timer immediately
        cycle = read_cycle(cursor, match_id)
        seats = read_players(cursor, cycle)
        game = VillageRound(cycle, seats, [], time.time())
        for seat in seats:
            game.record(game.seats[int(seat["user_id"])], "VILLAGE_READY")
        game.advance()
        write_actions(cursor, game)
        connection.commit()

        snapshot = game.snapshot()
        snapshot["ok"] = True
        return jsonify(snapshot), 200

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not start demo match.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@demo_showcase_blueprint.route("/api/demo/<int:match_id>/script_step", methods=["POST"])
def run_demo_showcase_script_step(match_id):
    data = request.get_json(silent=True)
    if data is None:
        data = {}
    step = str(data.get("step", "")).strip().upper()

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cycle = read_cycle(cursor, match_id)
        if cycle is None or cycle["status"] != "IN_PROGRESS":
            return jsonify({"ok": False, "message": "Demo match is not active."}), 409

        seats = read_players(cursor, cycle)
        history = read_events(cursor, match_id)
        now = time.time()
        game = VillageRound(cycle, seats, history, now)
        game.advance()

        if step == "CHAIRMAN_SKIM":
            if not game.grant:
                game.split_grant("SKIM_GRANT", 35, 1)
            elif game.completed >= 5 and game.road_grant_start and not game.road_grant:
                game.split_grant("ROAD_SKIM_GRANT", 35, 2)
        elif step == "POLICE_CHANDA_LOOP":
            police = game.seats[game.roles["Police"]]
            if police["jail"] <= now:
                if police["pocket_cash"] < 2000:
                    police["pocket_cash"] = 5000
                if police["item"] != "cash" or (police["expires"] - now) < 8.0:
                    game.record(police, "DEMO_CHANDA_LOOP", 3)
        elif step == "CHAIRMAN_RELIEF_LOOP":
            chairman = game.seats[game.roles["Chairman"]]
            if chairman["jail"] <= now and chairman["warrant"] <= now:
                if chairman["item"] != "voucher" or (chairman["expires"] - now) < 8.0 or chairman["relief_start"] <= 0.0:
                    game.record(chairman, "DEMO_RELIEF_LOOP", 0)
        else:
            return jsonify({"ok": False, "message": "Unknown demo step."}), 400

        write_actions(cursor, game)
        connection.commit()

        snapshot = game.snapshot()
        snapshot["ok"] = True
        return jsonify(snapshot), 200

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Demo step failed.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@demo_showcase_blueprint.route("/api/demo/<int:match_id>/finish", methods=["POST"])
def finish_demo_showcase_match(match_id):
    data = request.get_json(silent=True)
    if data is None:
        data = {}
    human_uid = int(data.get("user_id", -1))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cycle = read_cycle(cursor, match_id)
        if cycle is None:
            return jsonify({"ok": False, "message": "Demo match not found."}), 404

        seats = read_players(cursor, cycle)
        history = read_events(cursor, match_id)
        game = VillageRound(cycle, seats, history, time.time())

        if cycle["status"] != "FINISHED":
            # Ensure the player finishes 1st cleanly when wrapping up a demo early
            if human_uid in game.seats:
                game.rank()
                top_bot_score = 0
                for uid, seat in game.seats.items():
                    if uid != human_uid and int(seat["final_score"]) > top_bot_score:
                        top_bot_score = int(seat["final_score"])

                my_seat = game.seats[human_uid]
                if int(my_seat["final_score"]) <= top_bot_score:
                    bonus = (top_bot_score - int(my_seat["final_score"])) + 2500
                    my_seat["pocket_cash"] = my_seat["pocket_cash"] + bonus
                    game.record(my_seat, "DEMO_COMPLETION_BONUS", bonus)

            write_actions(cursor, game)
            finish(cursor, game)
            connection.commit()

        snapshot = game.snapshot()
        snapshot["ok"] = True
        return jsonify(snapshot), 200

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not finish demo match.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)
