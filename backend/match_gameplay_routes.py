# =============================================================================
# File: backend/match_gameplay_routes.py
# Purpose: Match Gameplay Routes (Start Cycle, Live Match State, Commit Action,
#          Snitch Alert, Police Arrest / Photo Bust, Cash Stash & Vault,
#          Player Transfers, Action Summary, Scandal Feed, and Daily Events).
# Tables Used: GAME_MATCH, PROJECT, ROUND, PLAYS, ROLE, TEAM, ACTS, PLAYER,
#              JOINS, NOTIFICATION
# =============================================================================

import random
import time
from flask import Blueprint, jsonify, request

from village_match_sql import serve_village
from database_connection import (
    open_database_connection,
    open_dictionary_cursor,
    close_database_resources,
)

match_gameplay_blueprint = Blueprint("match_gameplay", __name__)

# Budget & Quota ranges for Cycles 1, 2, and 3 (rolled randomly each match)
CYCLE_DEFINITIONS = {
    1: {
        "project_type": "Village Bridge B05 Construction",
        "grant_min_taka": 36000,
        "grant_max_taka": 56000,
        "quota_min_taka": 41000,
        "quota_max_taka": 61000,
    },
    2: {
        "project_type": "Village Arterial Road Repair",
        "grant_min_taka": 46000,
        "grant_max_taka": 68000,
        "quota_min_taka": 50000,
        "quota_max_taka": 72000,
    },
    3: {
        "project_type": "Union Health Clinic B18 Renovation",
        "grant_min_taka": 58000,
        "grant_max_taka": 84000,
        "quota_min_taka": 70000,
        "quota_max_taka": 96000,
    },
}

# Daily Village Events (picked without repeating during the same match)
DAILY_BULLETIN_EVENTS = [
    {
        "event_name": "Calm Village Morning",
        "description": "Normal Haat prices, standard Heat gain, and clear river crossings.",
        "heat_multiplier": 1.0,
        "haat_income_multiplier": 1.0,
        "ferry_fare_taka": 500,
    },
    {
        "event_name": "Haat Day & Monsoon Rain",
        "description": "Crowded market boosts Haat profits (+20%) while rain lowers Heat gain (-15%).",
        "heat_multiplier": 0.85,
        "haat_income_multiplier": 1.20,
        "ferry_fare_taka": 600,
    },
    {
        "event_name": "Onion & Rice Shortage",
        "description": "Sky-high Haat prices (+35% Wholesaler scam profit), but Reporter earns +25% tips.",
        "heat_multiplier": 1.05,
        "haat_income_multiplier": 1.35,
        "ferry_fare_taka": 500,
    },
    {
        "event_name": "Surprise District Audit",
        "description": "Strict officials watch the roads: every corrupt act builds +25% extra Heat!",
        "heat_multiplier": 1.25,
        "haat_income_multiplier": 1.0,
        "ferry_fare_taka": 500,
    },
    {
        "event_name": "Ministerial Visit",
        "description": "VIP convoy checks the Parishad! Ferry boats charge double fare (1,000 BDT).",
        "heat_multiplier": 1.15,
        "haat_income_multiplier": 1.10,
        "ferry_fare_taka": 1000,
    },
    {
        "event_name": "Festival Day",
        "description": "Villagers celebrate in the Haat! Shop Chanda & stall sales earn +25% extra Taka.",
        "heat_multiplier": 0.90,
        "haat_income_multiplier": 1.25,
        "ferry_fare_taka": 500,
    },
]

ACTIVE_SNITCH_WARRANTS = {}
SNITCH_WARRANT_DURATION_SECONDS = 40.0
VAULT_LAUNDERING_FEE_RATE = 0.10


# =============================================================================
# SIMPLE HELPER FUNCTIONS
# =============================================================================

# Pick a random Taka amount rounded to the nearest 1,000 BDT
def roll_random_taka_thousand(minimum_taka, maximum_taka):
    min_step = int(minimum_taka // 1000)
    max_step = int(maximum_taka // 1000)
    return random.randint(min_step, max_step) * 1000


# Look up full event details by name
def get_daily_event_details(event_name):
    for item in DAILY_BULLETIN_EVENTS:
        if item["event_name"] == event_name:
            return item
    return DAILY_BULLETIN_EVENTS[0]


# Pick a Daily Event that has not been used yet in this match
def pick_unused_daily_event(cursor, match_id):
    cursor.execute(
        "SELECT daily_event FROM ROUND WHERE match_id = %s AND daily_event IS NOT NULL",
        (match_id,),
    )
    used_rows = cursor.fetchall()

    used_names = []
    for row in used_rows:
        used_names.append(row["daily_event"])

    available = []
    for item in DAILY_BULLETIN_EVENTS:
        if item["event_name"] not in used_names:
            available.append(item)

    if len(available) == 0:
        return random.choice(DAILY_BULLETIN_EVENTS)
    return random.choice(available)


# Get the newest round number for a match
def get_latest_round_number(cursor, match_id):
    cursor.execute("SELECT MAX(round_no) AS latest_round_no FROM ROUND WHERE match_id = %s", (match_id,))
    row = cursor.fetchone()
    if row is None or row["latest_round_no"] is None:
        return None
    return int(row["latest_round_no"])


# Classify a numeric Heat value into a readable tier name
def get_heat_tier_label(heat_value):
    if heat_value >= 85.0:
        return "Most Wanted 85+"
    if heat_value >= 40.0:
        return "Arrestable 40+"
    if heat_value >= 15.0:
        return "Watched"
    return "Clean"


# Return active non-expired snitch warrants for non-live test matches
def get_active_warrants_for_match(match_id):
    now = time.time()
    raw_list = ACTIVE_SNITCH_WARRANTS.get(match_id, [])
    active_list = []
    for item in raw_list:
        seconds_left = item["expires_at_epoch"] - now
        if seconds_left > 0.0:
            entry = dict(item)
            entry["seconds_remaining"] = round(seconds_left, 1)
            active_list.append(entry)
    ACTIVE_SNITCH_WARRANTS[match_id] = active_list
    return active_list


# =============================================================================
# 1. START MATCH / CYCLE & LIVE MATCH STATE
# =============================================================================

@match_gameplay_blueprint.route("/api/matches/<int:match_id>/cycles/start", methods=["POST"])
def start_match_quota_cycle(match_id):
    data = request.get_json(silent=True)
    if data is None:
        data = {}

    round_no = int(data.get("round_no", 1))
    live_village = (data.get("live_village") is True)

    if live_village and round_no != 1:
        return jsonify({"ok": False, "message": "Village quotas advance automatically."}), 409
    if round_no < 1 or round_no > 3:
        return jsonify({"ok": False, "message": "Cycle number must be 1, 2, or 3."}), 400

    cycle_cfg = CYCLE_DEFINITIONS[round_no]
    grant_taka = roll_random_taka_thousand(cycle_cfg["grant_min_taka"], cycle_cfg["grant_max_taka"])
    quota_taka = roll_random_taka_thousand(cycle_cfg["quota_min_taka"], cycle_cfg["quota_max_taka"])

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("SELECT match_id, status FROM GAME_MATCH WHERE match_id = %s", (match_id,))
        match_row = cursor.fetchone()
        if match_row is None:
            return jsonify({"ok": False, "message": "Match not found."}), 404
        if match_row["status"] in ("FINISHED", "ABORTED"):
            return jsonify({"ok": False, "message": "Cannot start a cycle on a finished or aborted match."}), 409

        if round_no > 1:
            cursor.execute("SELECT phase FROM ROUND WHERE match_id = %s AND round_no = 1", (match_id,))
            first_round = cursor.fetchone()
            if first_round is not None and str(first_round["phase"]).startswith("VILLAGE_"):
                return jsonify({"ok": False, "message": "Village quotas advance automatically."}), 409

        cursor.execute("SELECT round_no FROM ROUND WHERE match_id = %s AND round_no = %s", (match_id, round_no))
        if cursor.fetchone() is not None:
            return jsonify({"ok": False, "message": "This quota cycle has already started."}), 409

        # Insert public works project
        cursor.execute(
            "INSERT INTO PROJECT (project_type, map_name, budget) VALUES (%s, 'Village_Map_corruption', %s)",
            (cycle_cfg["project_type"], grant_taka),
        )
        project_id = int(cursor.lastrowid)

        # Pick an unused Daily Event and insert the ROUND row
        chosen_event = pick_unused_daily_event(cursor, match_id)
        initial_phase = "VILLAGE_LOADING" if live_village else "OPENING_20S_GRANT"
        cursor.execute(
            """
            INSERT INTO ROUND (match_id, round_no, project_id, phase, daily_event, outcome)
            VALUES (%s, %s, %s, %s, %s, NULL)
            """,
            (match_id, round_no, project_id, initial_phase, chosen_event["event_name"]),
        )

        # Mark match IN_PROGRESS
        cursor.execute(
            "UPDATE GAME_MATCH SET status = 'IN_PROGRESS', treasury_total = %s WHERE match_id = %s",
            (quota_taka, match_id),
        )

        if round_no == 1:
            cursor.execute(
                "SELECT user_id, team_no FROM JOINS WHERE match_id = %s ORDER BY joined_at ASC",
                (match_id,),
            )
            seated_players = cursor.fetchall()

            if live_village:
                team_numbers = []
                for p in seated_players:
                    team_numbers.append(int(p["team_no"]))
                team_numbers.sort()
                if len(seated_players) != 5 or team_numbers != [1, 1, 1, 2, 2]:
                    connection.rollback()
                    return jsonify({"ok": False, "message": "Waiting for all five seats."}), 409

            if len(seated_players) == 0:
                connection.rollback()
                return jsonify({"ok": False, "message": "Cannot start match with zero players."}), 400

            cursor.execute("SELECT role_id, role_name, type FROM ROLE ORDER BY role_id ASC")
            all_roles = cursor.fetchall()

            syndicate_roles = []
            authority_roles = []
            for role in all_roles:
                if role["type"] == "Syndicate":
                    syndicate_roles.append(role)
                else:
                    authority_roles.append(role)

            random.shuffle(syndicate_roles)
            random.shuffle(authority_roles)

            explicit_roles = data.get("role_assignments", {})
            if live_village or not isinstance(explicit_roles, dict):
                explicit_roles = {}

            syn_index = 0
            auth_index = 0
            for seat in seated_players:
                seat_uid = int(seat["user_id"])
                seat_team = int(seat["team_no"])
                assigned_role = None

                # Use requested role if provided for practice/testing
                if str(seat_uid) in explicit_roles:
                    wanted_id = int(explicit_roles[str(seat_uid)])
                    for role in all_roles:
                        if int(role["role_id"]) == wanted_id:
                            assigned_role = role
                            break

                # Otherwise assign uniquely by team
                if assigned_role is None:
                    if seat_team == 1 and syn_index < len(syndicate_roles):
                        assigned_role = syndicate_roles[syn_index]
                        syn_index = syn_index + 1
                    elif seat_team == 2 and auth_index < len(authority_roles):
                        assigned_role = authority_roles[auth_index]
                        auth_index = auth_index + 1
                    elif syn_index < len(syndicate_roles):
                        assigned_role = syndicate_roles[syn_index]
                        syn_index = syn_index + 1
                    else:
                        assigned_role = authority_roles[auth_index % len(authority_roles)]
                        auth_index = auth_index + 1

                role_name = str(assigned_role["role_name"])
                start_cash = 0
                if "Politician" in role_name and not live_village:
                    start_cash = grant_taka
                elif "Wholesaler" in role_name:
                    start_cash = 6000
                elif "Reporter" in role_name:
                    start_cash = 2500
                elif "Police" in role_name:
                    start_cash = 1500

                cursor.execute(
                    """
                    INSERT INTO PLAYS
                        (user_id, match_id, round_no, role_id, pocket_cash, hidden_cash, heat, expose_meter)
                    VALUES (%s, %s, 1, %s, %s, 0, 0.00, 0.00)
                    """,
                    (seat_uid, match_id, int(assigned_role["role_id"]), start_cash),
                )
        else:
            # Carry over each player's cash, hidden stash, and heat from the previous round
            prev_round = round_no - 1
            cursor.execute(
                """
                SELECT
                    PLAYS.user_id,
                    PLAYS.role_id,
                    ROLE.role_name,
                    PLAYS.pocket_cash,
                    PLAYS.hidden_cash,
                    PLAYS.heat,
                    PLAYS.expose_meter
                FROM PLAYS
                INNER JOIN ROLE ON PLAYS.role_id = ROLE.role_id
                WHERE PLAYS.match_id = %s AND PLAYS.round_no = %s
                """,
                (match_id, prev_round),
            )
            prev_rows = cursor.fetchall()
            if len(prev_rows) == 0:
                connection.rollback()
                return jsonify({"ok": False, "message": "Previous cycle records not found for rollover."}), 400

            for prev in prev_rows:
                next_cash = int(prev["pocket_cash"])
                if "Politician" in str(prev["role_name"]):
                    next_cash = next_cash + grant_taka

                cursor.execute(
                    """
                    INSERT INTO PLAYS
                        (user_id, match_id, round_no, role_id, pocket_cash, hidden_cash, heat, expose_meter)
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                    """,
                    (
                        int(prev["user_id"]),
                        match_id,
                        round_no,
                        int(prev["role_id"]),
                        next_cash,
                        int(prev["hidden_cash"]),
                        float(prev["heat"]),
                        float(prev["expose_meter"]),
                    ),
                )

        connection.commit()
        return jsonify({
            "ok": True,
            "message": "Cycle " + str(round_no) + " started!",
            "match_id": match_id,
            "round_no": round_no,
            "project_id": project_id,
            "project_type": cycle_cfg["project_type"],
            "government_grant_taka": grant_taka,
            "syndicate_quota_taka": quota_taka,
            "phase": initial_phase,
            "daily_event": chosen_event,
        }), 201

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not start match cycle.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@match_gameplay_blueprint.route("/api/matches/<int:match_id>/state", methods=["GET"])
def get_live_match_state(match_id):
    # If this match is a live 3D village match, village_match_sql handles it directly
    live_reply = serve_village(match_id, "state")
    if live_reply is not None:
        return live_reply

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        latest_round = get_latest_round_number(cursor, match_id)
        if latest_round is None:
            return jsonify({"ok": False, "message": "Match has not started Cycle 1 yet."}), 404

        cursor.execute(
            """
            SELECT
                GAME_MATCH.match_id,
                GAME_MATCH.join_code,
                GAME_MATCH.mode,
                GAME_MATCH.status,
                GAME_MATCH.treasury_total AS syndicate_quota_taka,
                ROUND.round_no,
                ROUND.phase,
                ROUND.daily_event,
                ROUND.outcome,
                PROJECT.project_id,
                PROJECT.project_type,
                PROJECT.budget AS government_grant_taka
            FROM GAME_MATCH
            INNER JOIN ROUND ON GAME_MATCH.match_id = ROUND.match_id
            INNER JOIN PROJECT ON ROUND.project_id = PROJECT.project_id
            WHERE GAME_MATCH.match_id = %s AND ROUND.round_no = %s
            """,
            (match_id, latest_round),
        )
        cycle_row = cursor.fetchone()

        cursor.execute(
            """
            SELECT
                PLAYS.user_id,
                PLAYER.display_name,
                ROLE.role_id,
                ROLE.role_name,
                ROLE.type AS role_faction,
                JOINS.team_no,
                TEAM.team_name,
                TEAM.vault_cash,
                PLAYS.pocket_cash,
                PLAYS.hidden_cash,
                PLAYS.heat,
                PLAYS.expose_meter
            FROM PLAYS
            INNER JOIN PLAYER ON PLAYS.user_id = PLAYER.user_id
            INNER JOIN ROLE ON PLAYS.role_id = ROLE.role_id
            INNER JOIN JOINS ON PLAYS.user_id = JOINS.user_id AND PLAYS.match_id = JOINS.match_id
            LEFT JOIN TEAM ON JOINS.match_id = TEAM.match_id AND JOINS.team_no = TEAM.team_no
            WHERE PLAYS.match_id = %s AND PLAYS.round_no = %s
            ORDER BY JOINS.team_no ASC, PLAYS.user_id ASC
            """,
            (match_id, latest_round),
        )
        player_rows = cursor.fetchall()

        for row in player_rows:
            heat_val = float(row["heat"])
            row["heat"] = heat_val
            row["expose_meter"] = float(row["expose_meter"])
            row["heat_tier"] = get_heat_tier_label(heat_val)

        return jsonify({
            "ok": True,
            "cycle": cycle_row,
            "daily_event_details": get_daily_event_details(cycle_row["daily_event"]),
            "players": player_rows,
            "active_snitch_warrants": get_active_warrants_for_match(match_id),
        }), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Could not fetch live match state.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


# =============================================================================
# 2. RECORD A GAMEPLAY / CORRUPTION ACTION & VIEW ACTION BREAKDOWN
# =============================================================================

@match_gameplay_blueprint.route("/api/matches/<int:match_id>/actions/commit", methods=["POST"])
def commit_corruption_action(match_id):
    live_reply = serve_village(match_id, "commit")
    if live_reply is not None:
        return live_reply

    data = request.get_json(silent=True)
    if data is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    initiator_id = data.get("initiator_id")
    target_id = data.get("target_id", initiator_id)
    action_type = str(data.get("action_type", "")).strip().upper()
    cash_delta = int(data.get("cash_delta", 0))
    ledger_amount = int(data.get("amount", abs(cash_delta)))
    heat_delta = float(data.get("heat_delta", 0.0))
    expose_delta = float(data.get("expose_delta", 0.0))
    succeeded = bool(data.get("success", True))

    if initiator_id is None or action_type == "":
        return jsonify({"ok": False, "message": "initiator_id and action_type are required."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        round_no = get_latest_round_number(cursor, match_id)
        if round_no is None:
            return jsonify({"ok": False, "message": "No active cycle found for this match."}), 404

        cursor.execute("SELECT daily_event FROM ROUND WHERE match_id = %s AND round_no = %s", (match_id, round_no))
        event_info = get_daily_event_details(cursor.fetchone()["daily_event"])
        if heat_delta > 0.0:
            applied_heat = round(heat_delta * float(event_info["heat_multiplier"]), 2)
        else:
            applied_heat = round(heat_delta, 2)

        cursor.execute(
            "SELECT pocket_cash FROM PLAYS WHERE user_id = %s AND match_id = %s AND round_no = %s",
            (int(initiator_id), match_id, round_no),
        )
        play_row = cursor.fetchone()
        if play_row is None:
            return jsonify({"ok": False, "message": "Player is not active in this match cycle."}), 404
        if cash_delta < 0 and (int(play_row["pocket_cash"]) + cash_delta) < 0:
            return jsonify({"ok": False, "message": "Not enough cash in pocket for this action."}), 400

        cursor.execute(
            """
            INSERT INTO ACTS
                (initiator_id, target_id, match_id, round_no, action_type, amount, success, heat_delta)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
            """,
            (int(initiator_id), int(target_id), match_id, round_no, action_type, ledger_amount, succeeded, applied_heat),
        )
        act_id = int(cursor.lastrowid)

        cursor.execute(
            """
            UPDATE PLAYS
            SET pocket_cash = pocket_cash + %s,
                heat = GREATEST(0.00, LEAST(100.00, heat + %s)),
                expose_meter = GREATEST(0.00, LEAST(100.00, expose_meter + %s))
            WHERE user_id = %s AND match_id = %s AND round_no = %s
            """,
            (cash_delta, applied_heat, expose_delta, int(initiator_id), match_id, round_no),
        )

        cursor.execute(
            "SELECT pocket_cash, hidden_cash, heat, expose_meter FROM PLAYS WHERE user_id = %s AND match_id = %s AND round_no = %s",
            (int(initiator_id), match_id, round_no),
        )
        updated = cursor.fetchone()
        connection.commit()

        return jsonify({
            "ok": True,
            "act_id": act_id,
            "action_type": action_type,
            "applied_heat_delta": applied_heat,
            "pocket_cash": int(updated["pocket_cash"]),
            "hidden_cash": int(updated["hidden_cash"]),
            "heat": float(updated["heat"]),
            "expose_meter": float(updated["expose_meter"]),
        }), 201

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not record action.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@match_gameplay_blueprint.route("/api/matches/<int:match_id>/actions/summary", methods=["GET"])
def get_match_actions_summary(match_id):
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT
                ACTS.action_type,
                ROLE.role_name AS primary_role,
                COUNT(*) AS total_uses,
                SUM(ACTS.amount) AS total_taka_moved,
                ROUND(AVG(ACTS.heat_delta), 2) AS average_heat_delta
            FROM ACTS
            INNER JOIN PLAYS
                ON ACTS.initiator_id = PLAYS.user_id
               AND ACTS.match_id = PLAYS.match_id
               AND ACTS.round_no = PLAYS.round_no
            INNER JOIN ROLE
                ON PLAYS.role_id = ROLE.role_id
            WHERE ACTS.match_id = %s
            GROUP BY ACTS.action_type, ROLE.role_name
            ORDER BY total_taka_moved DESC, total_uses DESC
            """,
            (match_id,),
        )
        rows = cursor.fetchall()
        for row in rows:
            row["total_taka_moved"] = int(row["total_taka_moved"])
            row["average_heat_delta"] = float(row["average_heat_delta"])

        return jsonify({"ok": True, "match_id": match_id, "action_breakdown": rows}), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Could not load match action summary.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


# =============================================================================
# 3. SNITCH WARRANTS, ARRESTS & BUST SUMMARY
# =============================================================================

@match_gameplay_blueprint.route("/api/matches/<int:match_id>/snitch", methods=["POST"])
def submit_snitch_and_issue_40s_warrant(match_id):
    live_reply = serve_village(match_id, "snitch")
    if live_reply is not None:
        return live_reply

    data = request.get_json(silent=True)
    if data is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    snitcher_id = data.get("initiator_id")
    suspect_id = data.get("target_id")
    action_type = str(data.get("action_type", "SNITCH_WARRANT_ALERT")).strip().upper()
    heat_spike = float(data.get("heat_spike", 35.0))

    if snitcher_id is None or suspect_id is None:
        return jsonify({"ok": False, "message": "initiator_id and target_id are required."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        round_no = get_latest_round_number(cursor, match_id)
        if round_no is None:
            return jsonify({"ok": False, "message": "No active cycle found for this match."}), 404

        cursor.execute(
            """
            UPDATE PLAYS
            SET heat = LEAST(100.00, GREATEST(45.00, heat + %s)),
                expose_meter = LEAST(100.00, expose_meter + 25.00)
            WHERE user_id = %s AND match_id = %s AND round_no = %s
            """,
            (heat_spike, int(suspect_id), match_id, round_no),
        )

        cursor.execute(
            """
            INSERT INTO ACTS
                (initiator_id, target_id, match_id, round_no, action_type, amount, success, heat_delta)
            VALUES (%s, %s, %s, %s, %s, 0, TRUE, %s)
            """,
            (int(snitcher_id), int(suspect_id), match_id, round_no, action_type, heat_spike),
        )

        cursor.execute("SELECT display_name FROM PLAYER WHERE user_id = %s", (int(suspect_id),))
        suspect_row = cursor.fetchone()
        suspect_name = suspect_row["display_name"] if suspect_row is not None else "Suspect"

        cursor.execute(
            """
            SELECT PLAYS.user_id
            FROM PLAYS
            INNER JOIN ROLE ON PLAYS.role_id = ROLE.role_id
            WHERE PLAYS.match_id = %s AND PLAYS.round_no = %s AND ROLE.role_name LIKE '%Police%'
            LIMIT 1
            """,
            (match_id, round_no),
        )
        police_row = cursor.fetchone()

        cursor.execute(
            "INSERT INTO NOTIFICATION (user_id, title_text, message_text, is_read) VALUES (%s, %s, %s, FALSE)",
            (
                int(suspect_id),
                "PHONE ALERT: YOU WERE SNITCHED!",
                "Someone tipped off the Police! Stay hidden until the warrant expires.",
            ),
        )
        if police_row is not None:
            cursor.execute(
                "INSERT INTO NOTIFICATION (user_id, title_text, message_text, is_read) VALUES (%s, %s, %s, FALSE)",
                (
                    int(police_row["user_id"]),
                    "40s CAPTURE WARRANT!",
                    "Snitch tip on " + suspect_name + "! Arrest them before the warrant expires.",
                ),
            )

        connection.commit()

        now = time.time()
        warrant = {
            "target_user_id": int(suspect_id),
            "target_name": suspect_name,
            "snitcher_user_id": int(snitcher_id),
            "issued_at_epoch": now,
            "expires_at_epoch": now + SNITCH_WARRANT_DURATION_SECONDS,
            "duration_seconds": SNITCH_WARRANT_DURATION_SECONDS,
        }
        warrants = get_active_warrants_for_match(match_id)
        warrants.append(warrant)
        ACTIVE_SNITCH_WARRANTS[match_id] = warrants

        return jsonify({
            "ok": True,
            "message": "Snitch alert sent! Police have 40 seconds to capture the suspect.",
            "warrant": warrant,
        }), 201

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not submit snitch alert.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@match_gameplay_blueprint.route("/api/matches/<int:match_id>/arrest", methods=["POST"])
def execute_arrest_or_photo_bust(match_id):
    live_reply = serve_village(match_id, "arrest")
    if live_reply is not None:
        return live_reply

    data = request.get_json(silent=True)
    if data is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    officer_id = data.get("initiator_id")
    suspect_id = data.get("target_id")
    bust_type = str(data.get("action_type", "POLICE_TASER_ARREST")).strip().upper()
    is_double_bust = bool(data.get("double_bust", False))

    if officer_id is None or suspect_id is None:
        return jsonify({"ok": False, "message": "initiator_id and target_id are required."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        round_no = get_latest_round_number(cursor, match_id)
        if round_no is None:
            return jsonify({"ok": False, "message": "No active cycle found for this match."}), 404

        cursor.execute(
            """
            SELECT PLAYS.pocket_cash, PLAYS.heat, PLAYER.display_name
            FROM PLAYS
            INNER JOIN PLAYER ON PLAYS.user_id = PLAYER.user_id
            WHERE PLAYS.user_id = %s AND PLAYS.match_id = %s AND PLAYS.round_no = %s
            """,
            (int(suspect_id), match_id, round_no),
        )
        target_row = cursor.fetchone()
        if target_row is None:
            return jsonify({"ok": False, "message": "Target player not active in this cycle."}), 404

        target_heat = float(target_row["heat"])
        target_cash = int(target_row["pocket_cash"])
        target_name = target_row["display_name"]

        active_warrants = get_active_warrants_for_match(match_id)
        has_warrant = False
        for item in active_warrants:
            if int(item["target_user_id"]) == int(suspect_id):
                has_warrant = True
                break

        if bust_type in ("POLICE_TASER_ARREST", "POLICE_ARREST_JAIL") and target_heat < 40.0 and not has_warrant:
            return jsonify({"ok": False, "message": "Suspect Heat is below 40 and no active 40s Warrant exists!"}), 400

        # Count how many times this suspect was caught earlier in this match
        cursor.execute(
            """
            SELECT COUNT(*) AS prior_bust_count
            FROM ACTS
            WHERE target_id = %s
              AND match_id = %s
              AND action_type IN (
                  'POLICE_TASER_ARREST', 'POLICE_ARREST_JAIL', 'POLICE_SHOOT_ARREST',
                  'REPORTER_PHOTO_BUST', 'POLICE_LEAK_BUST'
              )
              AND success = TRUE
            """,
            (int(suspect_id), match_id),
        )
        offense_number = int(cursor.fetchone()["prior_bust_count"]) + 1

        if offense_number == 1:
            confiscation_rate = 0.45
            jail_seconds = 25
            min_penalty = 10000
        elif offense_number == 2:
            confiscation_rate = 0.70
            jail_seconds = 40
            min_penalty = 18000
        else:
            confiscation_rate = 1.00
            jail_seconds = 55
            min_penalty = 26000

        seized_cash = int(round(target_cash * confiscation_rate))
        if is_double_bust:
            seized_cash = min(target_cash, seized_cash * 2)
        authority_credit = max(seized_cash, min_penalty)
        if is_double_bust:
            authority_credit = authority_credit * 2

        cell_slot = (int(suspect_id) + offense_number - 1) % 4

        cursor.execute(
            """
            UPDATE PLAYS
            SET pocket_cash = GREATEST(0, pocket_cash - %s),
                heat = GREATEST(0.00, heat - 30.00),
                expose_meter = LEAST(100.00, expose_meter + 20.00)
            WHERE user_id = %s AND match_id = %s AND round_no = %s
            """,
            (seized_cash, int(suspect_id), match_id, round_no),
        )
        cursor.execute(
            "UPDATE TEAM SET vault_cash = vault_cash + %s WHERE match_id = %s AND team_no = 2",
            (authority_credit, match_id),
        )
        cursor.execute(
            """
            INSERT INTO ACTS
                (initiator_id, target_id, match_id, round_no, action_type, amount, success, heat_delta)
            VALUES (%s, %s, %s, %s, %s, %s, TRUE, -30.00)
            """,
            (int(officer_id), int(suspect_id), match_id, round_no, bust_type, seized_cash),
        )
        act_id = int(cursor.lastrowid)

        cursor.execute(
            "INSERT INTO NOTIFICATION (user_id, title_text, message_text, is_read) VALUES (%s, %s, %s, FALSE)",
            (
                int(suspect_id),
                "LOCKED IN THANA JAIL! (Offense #" + str(offense_number) + ")",
                target_name + " was caught! " + str(seized_cash) + " BDT confiscated; " + str(jail_seconds) + "s lockup.",
            ),
        )
        connection.commit()

        # Clear fulfilled warrant
        remaining = []
        for item in active_warrants:
            if int(item["target_user_id"]) != int(suspect_id):
                remaining.append(item)
        ACTIVE_SNITCH_WARRANTS[match_id] = remaining

        return jsonify({
            "ok": True,
            "act_id": act_id,
            "action_type": bust_type,
            "target_user_id": int(suspect_id),
            "target_name": target_name,
            "offense_number": offense_number,
            "confiscation_rate": confiscation_rate,
            "seized_pocket_cash_taka": seized_cash,
            "authority_score_credit_taka": authority_credit,
            "jail_duration_seconds": jail_seconds,
            "jail_cell_slot": cell_slot,
        }), 201

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not execute arrest or bust.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@match_gameplay_blueprint.route("/api/matches/<int:match_id>/busts/summary", methods=["GET"])
def get_match_busts_summary(match_id):
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT
                PLAYER.user_id,
                PLAYER.display_name,
                COUNT(ACTS.act_id) AS total_times_caught,
                COALESCE(SUM(ACTS.amount), 0) AS total_taka_confiscated
            FROM PLAYER
            INNER JOIN JOINS ON PLAYER.user_id = JOINS.user_id
            LEFT JOIN ACTS
                ON ACTS.target_id = PLAYER.user_id
               AND ACTS.match_id = JOINS.match_id
               AND ACTS.action_type IN (
                   'POLICE_TASER_ARREST', 'POLICE_ARREST_JAIL', 'POLICE_SHOOT_ARREST',
                   'REPORTER_PHOTO_BUST', 'POLICE_LEAK_BUST'
               )
               AND ACTS.success = TRUE
            WHERE JOINS.match_id = %s
            GROUP BY PLAYER.user_id, PLAYER.display_name
            ORDER BY total_times_caught DESC, total_taka_confiscated DESC
            """,
            (match_id,),
        )
        rows = cursor.fetchall()
        for row in rows:
            row["total_taka_confiscated"] = int(row["total_taka_confiscated"])

        return jsonify({"ok": True, "match_id": match_id, "bust_summary": rows}), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Could not load bust summary.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


# =============================================================================
# 4. HIDDEN STASH / VAULT DEPOSIT & WEALTH COMPARISON
# =============================================================================

@match_gameplay_blueprint.route("/api/matches/<int:match_id>/cash/transfer", methods=["POST"])
def transfer_cash_to_stash_or_vault(match_id):
    live_reply = serve_village(match_id, "cash")
    if live_reply is not None:
        return live_reply

    data = request.get_json(silent=True)
    if data is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    user_id = data.get("user_id")
    transfer_mode = str(data.get("transfer_type", "STASH_BANK")).strip().upper()
    amount = int(data.get("amount", 0))

    if user_id is None or amount <= 0:
        return jsonify({"ok": False, "message": "Valid user_id and positive Taka amount are required."}), 400
    if transfer_mode not in ("STASH_BANK", "VAULT_LAUNDER"):
        return jsonify({"ok": False, "message": "transfer_type must be STASH_BANK or VAULT_LAUNDER."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        round_no = get_latest_round_number(cursor, match_id)
        if round_no is None:
            return jsonify({"ok": False, "message": "No active cycle found."}), 404

        cursor.execute(
            """
            SELECT PLAYS.pocket_cash, JOINS.team_no
            FROM PLAYS
            INNER JOIN JOINS ON PLAYS.user_id = JOINS.user_id AND PLAYS.match_id = JOINS.match_id
            WHERE PLAYS.user_id = %s AND PLAYS.match_id = %s AND PLAYS.round_no = %s
            """,
            (int(user_id), match_id, round_no),
        )
        row = cursor.fetchone()
        if row is None:
            return jsonify({"ok": False, "message": "Player not active in this match cycle."}), 404
        if int(row["pocket_cash"]) < amount:
            return jsonify({"ok": False, "message": "Insufficient pocket cash for this transfer."}), 400

        team_no = int(row["team_no"])
        fee = 0
        net_amount = amount

        if transfer_mode == "STASH_BANK":
            cursor.execute(
                """
                UPDATE PLAYS
                SET pocket_cash = pocket_cash - %s, hidden_cash = hidden_cash + %s
                WHERE user_id = %s AND match_id = %s AND round_no = %s
                """,
                (amount, amount, int(user_id), match_id, round_no),
            )
        else:
            fee = int(round(amount * VAULT_LAUNDERING_FEE_RATE))
            net_amount = amount - fee
            cursor.execute(
                "UPDATE PLAYS SET pocket_cash = pocket_cash - %s WHERE user_id = %s AND match_id = %s AND round_no = %s",
                (amount, int(user_id), match_id, round_no),
            )
            cursor.execute(
                "UPDATE TEAM SET vault_cash = vault_cash + %s WHERE match_id = %s AND team_no = %s",
                (net_amount, match_id, team_no),
            )

        cursor.execute(
            """
            INSERT INTO ACTS
                (initiator_id, target_id, match_id, round_no, action_type, amount, success, heat_delta)
            VALUES (%s, %s, %s, %s, %s, %s, TRUE, 0.00)
            """,
            (int(user_id), int(user_id), match_id, round_no, transfer_mode, net_amount),
        )
        connection.commit()

        return jsonify({
            "ok": True,
            "transfer_type": transfer_mode,
            "gross_amount_taka": amount,
            "laundering_fee_taka": fee,
            "net_credited_taka": net_amount,
        }), 200

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not complete cash transfer.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@match_gameplay_blueprint.route("/api/matches/<int:match_id>/wealth/comparison", methods=["GET"])
def get_team_wealth_comparison(match_id):
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        round_no = get_latest_round_number(cursor, match_id)
        if round_no is None:
            return jsonify({"ok": False, "message": "No active cycle found."}), 404

        cursor.execute(
            """
            SELECT
                TEAM.team_no,
                TEAM.team_name,
                MAX(TEAM.vault_cash) AS vault_cash_taka,
                COALESCE(SUM(PLAYS.pocket_cash), 0) AS total_pocket_cash_taka,
                COALESCE(SUM(PLAYS.hidden_cash), 0) AS total_hidden_cash_taka
            FROM TEAM
            INNER JOIN JOINS ON TEAM.match_id = JOINS.match_id AND TEAM.team_no = JOINS.team_no
            INNER JOIN PLAYS ON JOINS.user_id = PLAYS.user_id AND JOINS.match_id = PLAYS.match_id AND PLAYS.round_no = %s
            WHERE TEAM.match_id = %s
            GROUP BY TEAM.team_no, TEAM.team_name
            ORDER BY TEAM.team_no ASC
            """,
            (round_no, match_id),
        )
        rows = cursor.fetchall()
        for row in rows:
            row["vault_cash_taka"] = int(row["vault_cash_taka"])
            row["total_pocket_cash_taka"] = int(row["total_pocket_cash_taka"])
            row["total_hidden_cash_taka"] = int(row["total_hidden_cash_taka"])

        return jsonify({"ok": True, "match_id": match_id, "round_no": round_no, "teams": rows}), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Could not load wealth comparison.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


# =============================================================================
# 5. INTER-PLAYER TRANSFERS, BRIBES & SCANDAL FEED
# =============================================================================

@match_gameplay_blueprint.route("/api/matches/<int:match_id>/interactions/transfer", methods=["POST"])
def execute_inter_player_interaction(match_id):
    live_reply = serve_village(match_id, "transfer")
    if live_reply is not None:
        return live_reply

    data = request.get_json(silent=True)
    if data is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    sender_id = data.get("initiator_id")
    receiver_id = data.get("target_id")
    interaction_type = str(data.get("action_type", "CONTRACT_BKASH")).strip().upper()
    amount = int(data.get("amount", 0))
    sender_heat = float(data.get("initiator_heat_delta", 0.0))
    receiver_heat = float(data.get("target_heat_delta", 0.0))

    if sender_id is None or receiver_id is None or amount <= 0:
        return jsonify({"ok": False, "message": "initiator_id, target_id, and positive amount are required."}), 400
    if int(sender_id) == int(receiver_id):
        return jsonify({"ok": False, "message": "Sender and receiver must be two different players."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        round_no = get_latest_round_number(cursor, match_id)
        if round_no is None:
            return jsonify({"ok": False, "message": "No active cycle found."}), 404

        cursor.execute(
            "SELECT pocket_cash FROM PLAYS WHERE user_id = %s AND match_id = %s AND round_no = %s",
            (int(sender_id), match_id, round_no),
        )
        sender_row = cursor.fetchone()
        if sender_row is None:
            return jsonify({"ok": False, "message": "Sender not active in this match cycle."}), 404
        if int(sender_row["pocket_cash"]) < amount:
            return jsonify({"ok": False, "message": "Not enough pocket cash for this transfer or bribe."}), 400

        cursor.execute(
            """
            UPDATE PLAYS
            SET pocket_cash = pocket_cash - %s,
                heat = GREATEST(0.00, LEAST(100.00, heat + %s))
            WHERE user_id = %s AND match_id = %s AND round_no = %s
            """,
            (amount, sender_heat, int(sender_id), match_id, round_no),
        )
        cursor.execute(
            """
            UPDATE PLAYS
            SET pocket_cash = pocket_cash + %s,
                heat = GREATEST(0.00, LEAST(100.00, heat + %s))
            WHERE user_id = %s AND match_id = %s AND round_no = %s
            """,
            (amount, receiver_heat, int(receiver_id), match_id, round_no),
        )

        if interaction_type == "CONTRACT_BKASH":
            cursor.execute(
                "UPDATE ROUND SET phase = 'ACTIVE_CYCLE' WHERE match_id = %s AND round_no = %s AND phase = 'OPENING_20S_GRANT'",
                (match_id, round_no),
            )

        cursor.execute(
            """
            INSERT INTO ACTS
                (initiator_id, target_id, match_id, round_no, action_type, amount, success, heat_delta)
            VALUES (%s, %s, %s, %s, %s, %s, TRUE, %s)
            """,
            (int(sender_id), int(receiver_id), match_id, round_no, interaction_type, amount, sender_heat + receiver_heat),
        )
        act_id = int(cursor.lastrowid)

        msg = "Received " + str(amount) + " BDT (" + interaction_type + ")."
        if interaction_type == "POLICE_GUSH_BRIBE":
            msg = "Prisoner paid " + str(amount) + " BDT bribe! Gate unlocked for escape window!"

        cursor.execute(
            "INSERT INTO NOTIFICATION (user_id, title_text, message_text, is_read) VALUES (%s, %s, %s, FALSE)",
            (int(receiver_id), "PHONE TRANSFER: " + interaction_type, msg),
        )
        connection.commit()

        triggers_chase = (interaction_type == "POLICE_GUSH_BRIBE")
        chase_seconds = 10.0 if triggers_chase else 0.0

        return jsonify({
            "ok": True,
            "act_id": act_id,
            "action_type": interaction_type,
            "amount_taka": amount,
            "triggers_10s_pistol_chase": triggers_chase,
            "pistol_chase_seconds": chase_seconds,
        }), 201

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not execute player transfer.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@match_gameplay_blueprint.route("/api/matches/<int:match_id>/interactions/feed", methods=["GET"])
def get_match_scandal_feed(match_id):
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT
                ACTS.act_id,
                ACTS.round_no,
                ACTS.action_type,
                ACTS.amount,
                ACTS.success,
                ACTS.heat_delta,
                ACTS.created_at,
                actor.user_id AS initiator_id,
                actor.display_name AS initiator_name,
                target.user_id AS target_id,
                target.display_name AS target_name
            FROM ACTS
            INNER JOIN PLAYER AS actor ON ACTS.initiator_id = actor.user_id
            INNER JOIN PLAYER AS target ON ACTS.target_id = target.user_id
            WHERE ACTS.match_id = %s
            ORDER BY ACTS.created_at DESC, ACTS.act_id DESC
            LIMIT 50
            """,
            (match_id,),
        )
        rows = cursor.fetchall()
        for row in rows:
            row["heat_delta"] = float(row["heat_delta"])

        return jsonify({"ok": True, "match_id": match_id, "scandal_feed": rows}), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Could not load match scandal feed.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


# =============================================================================
# 6. DAILY EVENTS ROLL & TIMELINE
# =============================================================================

@match_gameplay_blueprint.route("/api/matches/<int:match_id>/events/roll", methods=["POST"])
def reroll_cycle_daily_event(match_id):
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        round_no = get_latest_round_number(cursor, match_id)
        if round_no is None:
            return jsonify({"ok": False, "message": "No active cycle found."}), 404

        chosen_event = pick_unused_daily_event(cursor, match_id)
        cursor.execute(
            "UPDATE ROUND SET daily_event = %s WHERE match_id = %s AND round_no = %s",
            (chosen_event["event_name"], match_id, round_no),
        )
        connection.commit()

        return jsonify({
            "ok": True,
            "match_id": match_id,
            "round_no": round_no,
            "daily_event": chosen_event,
        }), 200

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not roll Daily Bulletin event.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


@match_gameplay_blueprint.route("/api/matches/<int:match_id>/events/timeline", methods=["GET"])
def get_match_events_timeline(match_id):
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT
                ROUND.round_no,
                ROUND.phase,
                ROUND.daily_event,
                ROUND.outcome,
                PROJECT.project_type,
                PROJECT.budget AS government_grant_taka,
                GAME_MATCH.status AS match_status,
                GAME_MATCH.treasury_total AS active_quota_taka
            FROM ROUND
            INNER JOIN GAME_MATCH ON ROUND.match_id = GAME_MATCH.match_id
            INNER JOIN PROJECT ON ROUND.project_id = PROJECT.project_id
            WHERE ROUND.match_id = %s
            ORDER BY ROUND.round_no ASC
            """,
            (match_id,),
        )
        rows = cursor.fetchall()
        for row in rows:
            row["event_modifiers"] = get_daily_event_details(row["daily_event"])

        return jsonify({"ok": True, "match_id": match_id, "timeline": rows}), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Could not load match event timeline.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)
