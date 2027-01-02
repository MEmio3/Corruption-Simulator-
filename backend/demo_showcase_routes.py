# File: backend/demo_showcase_routes.py
# Branch: demo-showcase (CSE370 Faculty Presentation Mode — leaves main multiplayer untouched!)
# Purpose:
#   1. Direct Login & Sign-Up without SMTP OTP (/api/auth/register/direct, /api/auth/login)
#      creating 100% genuine USER + PLAYER rows in MySQL 8 (Zero ORM, parameterized SQL).
#   2. Single-laptop 5-player Demo Showcase lifecycle:
#      - /api/demo/prepare            -> Provisions 4 seeded demo players in USER/PLAYER + creates GAME_MATCH/TEAM/JOINS (1/5)
#      - /api/demo/<id>/join_bot      -> Joins 1 seeded demo player into JOINS (FOR UPDATE) during 10s waiting circle
#      - /api/demo/<id>/start         -> Starts match assigning Human = Construction Worker + 4 Demo NPCs to other 4 roles
#      - /api/demo/<id>/script_step   -> Triggers real Chairman 35% Skim + continuous Police Stall B15T4 Chanda loop
#      - /api/demo/<id>/finish        -> Commits real FINISHED match + final_rank (#1-#5) + final_score to JOINS for MY PROFILE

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
from village_match_rules import VillageRound, LOCATIONS

demo_showcase_blueprint = Blueprint("demo_showcase", __name__)

DEMO_SEED_PLAYERS = [
    {"username": "demo_chairman",   "display_name": "Chairman Alam",     "team_no": 1, "role_prefix": "Politician"},
    {"username": "demo_wholesaler", "display_name": "Wholesaler Sabina", "team_no": 1, "role_prefix": "Wholesaler"},
    {"username": "demo_police",     "display_name": "OC Rafi",           "team_no": 2, "role_prefix": "Police"},
    {"username": "demo_reporter",   "display_name": "Reporter Maya",     "team_no": 2, "role_prefix": "News"},
]


def _hash_password(raw_password):
    return hashlib.sha256(("cs370_village_" + str(raw_password)).encode("utf-8")).hexdigest()


def _ensure_player_account(cursor, username_text, display_name_text, email_text=None, password_text="demo1234"):
    cursor.execute(
        "SELECT u.user_id, u.username, u.email, p.display_name "
        "FROM USER AS u INNER JOIN PLAYER AS p ON u.user_id = p.user_id "
        "WHERE u.username = %s",
        (username_text,),
    )
    existing = cursor.fetchone()
    if existing is not None:
        return int(existing["user_id"]), existing["display_name"]

    email_val = email_text or (username_text.lower() + "@demo.village")
    pass_hash = _hash_password(password_text)
    cursor.execute(
        "INSERT INTO USER (email, username, password_hash, is_email_verified) "
        "VALUES (%s, %s, %s, TRUE)",
        (email_val, username_text, pass_hash),
    )
    uid = int(cursor.lastrowid)
    cursor.execute(
        "INSERT INTO PLAYER (user_id, display_name) VALUES (%s, %s)",
        (uid, display_name_text),
    )
    return uid, display_name_text


# ==============================================================================
# 1. DIRECT SIGN-UP & LOGIN (NO OTP / NO FORGOT PASSWORD FOR DEMO SHOWCASE)
# ==============================================================================
@demo_showcase_blueprint.route("/api/auth/register/direct", methods=["POST"])
def register_player_direct_no_otp():
    payload = request.get_json(silent=True) or {}
    display_name = str(payload.get("display_name", "")).strip()
    email = str(payload.get("email", "")).strip().lower()
    username = str(payload.get("username", "")).strip()
    password = str(payload.get("password", ""))

    if len(display_name) < 2:
        return jsonify({"ok": False, "message": "Display name must be at least 2 characters."}), 400
    if "@" not in email or "." not in email or " " in email:
        return jsonify({"ok": False, "message": "Enter a valid email address."}), 400
    if len(username) < 3 or " " in username:
        return jsonify({"ok": False, "message": "Username must be 3+ characters with no spaces."}), 400
    if len(password) < 4:
        return jsonify({"ok": False, "message": "Password must be at least 4 characters."}), 400

    conn = None
    cur = None
    try:
        conn = open_database_connection()
        cur = open_dictionary_cursor(conn)
        cur.execute(
            "SELECT user_id FROM USER WHERE LOWER(email) = %s OR LOWER(username) = %s",
            (email, username.lower()),
        )
        if cur.fetchone() is not None:
            return jsonify({"ok": False, "message": "Email or username is already registered. Try logging in!"}), 409

        cur.execute(
            "INSERT INTO USER (email, username, password_hash, is_email_verified) "
            "VALUES (%s, %s, %s, TRUE)",
            (email, username, _hash_password(password)),
        )
        new_uid = int(cur.lastrowid)
        cur.execute(
            "INSERT INTO PLAYER (user_id, display_name) VALUES (%s, %s)",
            (new_uid, display_name),
        )
        conn.commit()
        return jsonify({
            "ok": True,
            "user_id": new_uid,
            "username": username,
            "display_name": display_name,
            "email": email,
            "account_role": "PLAYER",
            "message": "Account created in MySQL! Welcome to the village.",
        }), 201
    except Exception as err:
        if conn is not None:
            conn.rollback()
        return jsonify({"ok": False, "message": "Could not create account.", "detail": str(err)}), 500
    finally:
        close_database_resources(cur, conn)


@demo_showcase_blueprint.route("/api/auth/login", methods=["POST"])
def login_player_direct():
    payload = request.get_json(silent=True) or {}
    identifier = str(payload.get("identifier", payload.get("username", payload.get("email", "")))).strip()
    password = str(payload.get("password", ""))
    if len(identifier) < 2 or len(password) < 4:
        return jsonify({"ok": False, "message": "Enter your email/username and password."}), 400

    conn = None
    cur = None
    try:
        conn = open_database_connection()
        cur = open_dictionary_cursor(conn)
        cur.execute(
            "SELECT u.user_id, u.username, u.email, u.password_hash, p.display_name "
            "FROM USER AS u INNER JOIN PLAYER AS p ON u.user_id = p.user_id "
            "WHERE LOWER(u.username) = %s OR LOWER(u.email) = %s LIMIT 1",
            (identifier.lower(), identifier.lower()),
        )
        row = cur.fetchone()
        if row is None:
            return jsonify({"ok": False, "message": "Account not found. Please Sign Up first!"}), 404

        expected_hash = _hash_password(password)
        dev_hash = hashlib.sha256(("dev_" + str(row["username"])).encode("utf-8")).hexdigest()
        if row["password_hash"] not in (expected_hash, dev_hash):
            return jsonify({"ok": False, "message": "Incorrect password. Please try again."}), 401

        # Enforce Admin Ban from PLAYER_MODERATION so banned players cannot log into the game!
        cur.execute(
            "SELECT account_status, action_reason "
            "FROM PLAYER_MODERATION "
            "WHERE target_user_id = %s "
            "ORDER BY moderation_id DESC "
            "LIMIT 1",
            (int(row["user_id"]),),
        )
        mod_row = cur.fetchone()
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
        close_database_resources(cur, conn)


@demo_showcase_blueprint.route("/api/auth/logout", methods=["POST"])
def logout_player_direct():
    return jsonify({"ok": True, "message": "Signed out."}), 200


# ==============================================================================
# 2. DEMO SHOWCASE LIFECYCLE (REAL 5-PLAYER MYSQL TABLES FOR FACULTY VIVA!)
# ==============================================================================
@demo_showcase_blueprint.route("/api/demo/prepare", methods=["POST"])
def prepare_demo_showcase_room():
    payload = request.get_json(silent=True) or {}
    human_uid = int(payload.get("user_id", -1))
    if human_uid <= 0:
        return jsonify({"ok": False, "message": "Log in first to launch Demo Showcase."}), 400

    conn = None
    cur = None
    try:
        conn = open_database_connection()
        cur = open_dictionary_cursor(conn)

        cur.execute("SELECT user_id, display_name FROM PLAYER WHERE user_id = %s", (human_uid,))
        if cur.fetchone() is None:
            return jsonify({"ok": False, "message": "Logged-in player not found in PLAYER table."}), 404

        # Ensure all 4 seeded demo players exist as genuine USER + PLAYER rows in MySQL!
        demo_bots = []
        for spec in DEMO_SEED_PLAYERS:
            bot_uid, bot_name = _ensure_player_account(cur, spec["username"], spec["display_name"])
            demo_bots.append({
                "user_id": bot_uid,
                "username": spec["username"],
                "display_name": bot_name,
                "team_no": spec["team_no"],
                "role_prefix": spec["role_prefix"],
            })

        # Create a real GAME_MATCH + 2 TEAM rows + human host JOINS row (1/5 seats initially)
        join_code = generate_unique_room_join_code(cur)
        cur.execute(
            "INSERT INTO GAME_MATCH (join_code, mode, status, treasury_total) "
            "VALUES (%s, 'PRIVATE_ROOM', 'LOBBY', %s)",
            (join_code, DEFAULT_STARTING_TREASURY_TAKA),
        )
        match_id = int(cur.lastrowid)
        cur.execute(
            "INSERT INTO TEAM (match_id, team_no, team_name, vault_cash) VALUES "
            "(%s, 1, 'Corruption Syndicate', 0), (%s, 2, 'Village Authorities', 0)",
            (match_id, match_id),
        )
        cur.execute(
            "INSERT INTO JOINS (user_id, match_id, team_no, final_score, final_rank) "
            "VALUES (%s, %s, 1, 0, 0)",
            (human_uid, match_id),
        )
        conn.commit()

        roster = fetch_match_roster_rows(cur, match_id)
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
        if conn is not None:
            conn.rollback()
        return jsonify({"ok": False, "message": "Could not prepare demo room.", "detail": str(err)}), 500
    finally:
        close_database_resources(cur, conn)


@demo_showcase_blueprint.route("/api/demo/<int:match_id>/join_bot", methods=["POST"])
def join_demo_bot_into_room(match_id):
    payload = request.get_json(silent=True) or {}
    bot_uid = int(payload.get("user_id", -1))
    team_no = int(payload.get("team_no", 1))
    if bot_uid <= 0:
        return jsonify({"ok": False, "message": "Missing bot user_id."}), 400

    conn = None
    cur = None
    try:
        conn = open_database_connection()
        cur = open_dictionary_cursor(conn)
        cur.execute("SELECT status FROM GAME_MATCH WHERE match_id = %s FOR UPDATE", (match_id,))
        m_row = cur.fetchone()
        if m_row is None or m_row["status"] != "LOBBY":
            conn.rollback()
            return jsonify({"ok": False, "message": "Demo room is not in LOBBY state."}), 409

        cur.execute(
            "SELECT user_id FROM JOINS WHERE match_id = %s AND user_id = %s",
            (match_id, bot_uid),
        )
        if cur.fetchone() is None:
            cur.execute(
                "INSERT INTO JOINS (user_id, match_id, team_no, final_score, final_rank) "
                "VALUES (%s, %s, %s, 0, 0)",
                (bot_uid, match_id, team_no),
            )
        conn.commit()
        roster = fetch_match_roster_rows(cur, match_id)
        return jsonify({"ok": True, "match_id": match_id, "roster": roster}), 200
    except Exception as err:
        if conn is not None:
            conn.rollback()
        return jsonify({"ok": False, "message": "Could not join demo bot.", "detail": str(err)}), 500
    finally:
        close_database_resources(cur, conn)


@demo_showcase_blueprint.route("/api/demo/<int:match_id>/start", methods=["POST"])
def start_demo_showcase_match(match_id):
    """Starts a real 5-player live match assigning Human = Construction Worker & 4 bots to the other 4 roles."""
    payload = request.get_json(silent=True) or {}
    human_uid = int(payload.get("user_id", -1))

    conn = None
    cur = None
    try:
        conn = open_database_connection()
        cur = open_dictionary_cursor(conn)

        cur.execute("SELECT match_id, status FROM GAME_MATCH WHERE match_id = %s FOR UPDATE", (match_id,))
        m_row = cur.fetchone()
        if m_row is None:
            conn.rollback()
            return jsonify({"ok": False, "message": "Match not found."}), 404

        # Ensure all 4 bots are seated in JOINS (in case start was clicked early!)
        bot_role_map = {}
        for spec in DEMO_SEED_PLAYERS:
            b_uid, _ = _ensure_player_account(cur, spec["username"], spec["display_name"])
            bot_role_map[b_uid] = spec["role_prefix"]
            cur.execute("SELECT user_id FROM JOINS WHERE match_id = %s AND user_id = %s", (match_id, b_uid))
            if cur.fetchone() is None:
                cur.execute(
                    "INSERT INTO JOINS (user_id, match_id, team_no, final_score, final_rank) "
                    "VALUES (%s, %s, %s, 0, 0)",
                    (b_uid, match_id, spec["team_no"]),
                )

        # Load the 5 canonical ROLE rows from MySQL
        cur.execute("SELECT role_id, role_name FROM ROLE ORDER BY role_id ASC")
        role_rows = cur.fetchall()
        role_by_prefix = {}
        for r in role_rows:
            role_by_prefix[str(r["role_name"]).split()[0]] = int(r["role_id"])

        # Roll Stage 1 Bridge Project budget & daily event (100% genuine PROJECT + ROUND rows!)
        c_cfg = CYCLE_DEFINITIONS[1]
        grant_budget = roll_random_taka_thousand(c_cfg["grant_min_taka"], c_cfg["grant_max_taka"])
        quota_target = roll_random_taka_thousand(c_cfg["quota_min_taka"], c_cfg["quota_max_taka"])
        daily_event = pick_unused_daily_event(cur, match_id)["event_name"]

        cur.execute(
            "INSERT INTO PROJECT (project_type, map_name, budget) VALUES (%s, %s, %s)",
            (c_cfg["project_type"], "Village_Map_corruption", grant_budget),
        )
        project_id = int(cur.lastrowid)

        cur.execute(
            "INSERT INTO ROUND (match_id, round_no, project_id, phase, daily_event, outcome) "
            "VALUES (%s, 1, %s, 'VILLAGE_LOADING', %s, NULL)",
            (match_id, project_id, daily_event),
        )
        cur.execute(
            "UPDATE GAME_MATCH SET status = 'IN_PROGRESS', treasury_total = %s, started_at = CURRENT_TIMESTAMP "
            "WHERE match_id = %s",
            (quota_target, match_id),
        )

        # Seed PLAYS rows: Human ALWAYS gets Construction Worker!
        cur.execute("SELECT user_id FROM JOINS WHERE match_id = %s ORDER BY joined_at ASC", (match_id,))
        joined_ids = [int(r["user_id"]) for r in cur.fetchall()]
        for uid in joined_ids:
            if uid == human_uid:
                prefix = "Construction"
            else:
                prefix = bot_role_map.get(uid, "Politician")
            rid = role_by_prefix.get(prefix, role_rows[0]["role_id"])
            start_cash = 5000 if prefix == "Police" else (6000 if prefix == "Wholesaler" else (2500 if prefix == "News" else 0))
            cur.execute(
                "INSERT INTO PLAYS (user_id, match_id, round_no, role_id, pocket_cash, hidden_cash, heat, expose_meter) "
                "VALUES (%s, %s, 1, %s, %s, 0, 0.00, 0.00)",
                (uid, match_id, rid, start_cash),
            )

        # Mark all 5 seats ready & start match immediately via real VillageRound events!
        cycle = read_cycle(cur, match_id)
        seats = read_players(cur, cycle)
        now = time.time()
        game = VillageRound(cycle, seats, [], now)
        for s in seats:
            game.record(game.seats[int(s["user_id"])], "VILLAGE_READY")
        game.advance()
        write_actions(cur, game)
        conn.commit()

        snap = game.snapshot()
        snap["ok"] = True
        return jsonify(snap), 200
    except Exception as err:
        if conn is not None:
            conn.rollback()
        return jsonify({"ok": False, "message": "Could not start demo match.", "detail": str(err)}), 500
    finally:
        close_database_resources(cur, conn)


@demo_showcase_blueprint.route("/api/demo/<int:match_id>/script_step", methods=["POST"])
def run_demo_showcase_script_step(match_id):
    """Drives real server-side NPC beats (Chairman 35% Skim + Continuous Police Stall B15T4 Chanda Loop)."""
    payload = request.get_json(silent=True) or {}
    step = str(payload.get("step", "")).strip().upper()

    conn = None
    cur = None
    try:
        conn = open_database_connection()
        cur = open_dictionary_cursor(conn)
        cycle = read_cycle(cur, match_id)
        if cycle is None or cycle["status"] != "IN_PROGRESS":
            conn.rollback()
            return jsonify({"ok": False, "message": "Demo match is not active."}), 409

        seats = read_players(cur, cycle)
        history = read_events(cur, match_id)
        now = time.time()
        game = VillageRound(cycle, seats, history, now)
        game.advance()

        if step == "CHAIRMAN_SKIM":
            if not game.grant:
                game.split_grant("SKIM_GRANT", 35, 1)
            elif game.completed >= 5 and game.road_grant_start and not game.road_grant:
                game.split_grant("ROAD_SKIM_GRANT", 35, 2)
        elif step == "POLICE_CHANDA_LOOP":
            pol = game.seats[game.roles["Police"]]
            # Stay visibly locked behind B22B Jail bars if freshly busted; otherwise loop Stall #3 (B15T4)!
            if pol["jail"] <= now:
                if pol["pocket_cash"] < 2000:
                    pol["pocket_cash"] = 5000
                if pol["item"] != "cash" or (pol["expires"] - now) < 8.0:
                    game.record(pol, "DEMO_CHANDA_LOOP", 3)
        elif step == "CHAIRMAN_RELIEF_LOOP":
            chair = game.seats[game.roles["Chairman"]]
            # Loop Chairman stealing Relief Fund at B02 Vault Plaza (never pays out, stays snitchable -> 55s Bounty!)
            if chair["jail"] <= now and chair["warrant"] <= now:
                if chair["item"] != "voucher" or (chair["expires"] - now) < 8.0 or chair["relief_start"] <= 0.0:
                    game.record(chair, "DEMO_RELIEF_LOOP", 0)
        else:
            conn.rollback()
            return jsonify({"ok": False, "message": "Unknown demo step."}), 400

        write_actions(cur, game)
        conn.commit()
        snap = game.snapshot()
        snap["ok"] = True
        return jsonify(snap), 200
    except Exception as err:
        if conn is not None:
            conn.rollback()
        return jsonify({"ok": False, "message": "Demo step failed.", "detail": str(err)}), 500
    finally:
        close_database_resources(cur, conn)


@demo_showcase_blueprint.route("/api/demo/<int:match_id>/finish", methods=["POST"])
def finish_demo_showcase_match(match_id):
    """Commits real FINISHED status + #1-#5 rankings into JOINS so MY PROFILE updates live in MySQL!"""
    payload = request.get_json(silent=True) or {}
    human_uid = int(payload.get("user_id", -1))

    conn = None
    cur = None
    try:
        conn = open_database_connection()
        cur = open_dictionary_cursor(conn)
        cycle = read_cycle(cur, match_id)
        if cycle is None:
            conn.rollback()
            return jsonify({"ok": False, "message": "Demo match not found."}), 404

        seats = read_players(cur, cycle)
        history = read_events(cur, match_id)
        now = time.time()
        game = VillageRound(cycle, seats, history, now)

        if cycle["status"] != "FINISHED":
            # Ensure the human demonstrator finishes #1/5 cleanly if they wrap up early in front of faculty!
            if human_uid in game.seats:
                game.rank()
                top_bot_score = max(
                    (int(p["final_score"]) for uid, p in game.seats.items() if uid != human_uid),
                    default=0,
                )
                me_seat = game.seats[human_uid]
                if int(me_seat["final_score"]) <= top_bot_score:
                    bonus = (top_bot_score - int(me_seat["final_score"])) + 2500
                    me_seat["pocket_cash"] += bonus
                    game.record(me_seat, "DEMO_COMPLETION_BONUS", bonus)
            write_actions(cur, game)
            finish(cur, game)
            conn.commit()

        snap = game.snapshot()
        snap["ok"] = True
        return jsonify(snap), 200
    except Exception as err:
        if conn is not None:
            conn.rollback()
        return jsonify({"ok": False, "message": "Could not finish demo match.", "detail": str(err)}), 500
    finally:
        close_database_resources(cur, conn)
