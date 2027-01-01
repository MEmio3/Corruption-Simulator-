# File: backend/match_gameplay_routes.py
# Purpose: Official CSE370 Features #6, #7, #8, #9, #10, and #11 — Full 15-Minute Village
#          Gameplay SQL Engine (3 Quota Cycles, Randomized Ministry Grants, Circular Corruption
#          Actions, 40s Snitch Warrant + Taser Jail Arrest + Repeat-Offender Escalation + 10s Chase,
#          3-Tier Stash/Vault Laundering, Inter-Player bKash/Bamboo/Bribe Feed, and Daily Events).
# Tables Used: GAME_MATCH, PROJECT, ROUND, PLAYS, ROLE, TEAM, ACTS, PLAYER, JOINS, NOTIFICATION
# Rule: Uses raw parameterized MySQL SQL via mysql-connector-python ONLY (strictly NO ORM!).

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

# Unpredictable per-cycle Government Grant & Syndicate Quota ranges (rounded to nearest 1,000 BDT)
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

# Non-repeating Daily Bulletin world events (Feature #11)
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

# Repeat-offender bust/arrest action types used for escalating confiscation & jail times
BUST_ACTION_TYPES = (
    "POLICE_TASER_ARREST",
    "POLICE_ARREST_JAIL",
    "POLICE_SHOOT_ARREST",
    "REPORTER_PHOTO_BUST",
    "POLICE_LEAK_BUST",
)

# Live in-memory active 40-second Police Snitch Warrants keyed by match_id (ephemeral timer state;
# every actual snitch & arrest is still persisted permanently in MySQL ACTS & NOTIFICATION!)
ACTIVE_SNITCH_WARRANTS = {}
SNITCH_WARRANT_DURATION_SECONDS = 40.0
VAULT_LAUNDERING_FEE_RATE = 0.10


# Helper: Roll a random Taka amount rounded cleanly to the nearest 1,000 BDT
def roll_random_taka_thousand(minimum_taka, maximum_taka):
    minimum_steps = int(minimum_taka // 1000)
    maximum_steps = int(maximum_taka // 1000)
    chosen_step = random.randint(minimum_steps, maximum_steps)
    return chosen_step * 1000


# Helper: Find the event metadata dictionary matching an event name
def get_daily_event_details(event_name):
    for i in range(len(DAILY_BULLETIN_EVENTS)):
        event_item = DAILY_BULLETIN_EVENTS[i]
        if event_item["event_name"] == event_name:
            return event_item
    return DAILY_BULLETIN_EVENTS[0]


# Helper: Roll a non-repeating Daily Bulletin event using prior ROUND rows for this match
def pick_unused_daily_event(database_cursor, match_id):
    used_events_sql = (
        "SELECT daily_event "
        "FROM ROUND "
        "WHERE match_id = %s AND daily_event IS NOT NULL"
    )
    database_cursor.execute(used_events_sql, (match_id,))
    used_rows = database_cursor.fetchall()

    used_event_names = []
    for i in range(len(used_rows)):
        used_event_names.append(used_rows[i]["daily_event"])

    available_events = []
    for i in range(len(DAILY_BULLETIN_EVENTS)):
        candidate_event = DAILY_BULLETIN_EVENTS[i]
        if candidate_event["event_name"] not in used_event_names:
            available_events.append(candidate_event)

    if len(available_events) == 0:
        return random.choice(DAILY_BULLETIN_EVENTS)
    return random.choice(available_events)


# Helper: Find the latest active round_no for a match
def get_latest_round_number(database_cursor, match_id):
    latest_round_sql = (
        "SELECT MAX(round_no) AS latest_round_no "
        "FROM ROUND "
        "WHERE match_id = %s"
    )
    database_cursor.execute(latest_round_sql, (match_id,))
    latest_row = database_cursor.fetchone()
    if latest_row is None or latest_row["latest_round_no"] is None:
        return None
    return int(latest_row["latest_round_no"])


# Helper: Return non-expired 40-second Snitch Warrants for a match
def get_active_warrants_for_match(match_id):
    current_timestamp = time.time()
    match_warrants = ACTIVE_SNITCH_WARRANTS.get(match_id, [])
    still_active_list = []
    for i in range(len(match_warrants)):
        warrant_item = match_warrants[i]
        seconds_left = warrant_item["expires_at_epoch"] - current_timestamp
        if seconds_left > 0.0:
            warrant_copy = dict(warrant_item)
            warrant_copy["seconds_remaining"] = round(seconds_left, 1)
            still_active_list.append(warrant_copy)
    ACTIVE_SNITCH_WARRANTS[match_id] = still_active_list
    return still_active_list


# ==============================================================================
# FEATURE #6: 15-MINUTE 3-CYCLE QUOTA LIFECYCLE & UNPREDICTABLE GRANTS
# ==============================================================================
# Keep the same five action routes and state endpoint. Only live village rounds
# use the timed rules. A client cannot opt out after a room has started.
@match_gameplay_blueprint.before_request
def dispatch_village_input():
    operations = {
        "get_live_match_state": "state",
        "commit_corruption_action": "commit",
        "submit_snitch_and_issue_40s_warrant": "snitch",
        "execute_arrest_or_photo_bust": "arrest",
        "transfer_cash_to_stash_or_vault": "cash",
        "execute_inter_player_interaction": "transfer",
    }
    operation = operations.get(request.endpoint.split(".")[-1])
    if operation and request.method != "OPTIONS":
        return serve_village(request.view_args["match_id"], operation, CYCLE_DEFINITIONS,
                             roll_random_taka_thousand, pick_unused_daily_event)
    return None


@match_gameplay_blueprint.route("/api/matches/<int:match_id>/cycles/start", methods=["POST"])
def start_match_quota_cycle(match_id):
    request_payload = request.get_json(silent=True)
    if request_payload is None:
        request_payload = {}

    requested_round_number = int(request_payload.get("round_no", 1))
    live_village = request_payload.get("live_village") is True
    if live_village and requested_round_number != 1:
        return jsonify(ok=False, message="Village quotas advance automatically."), 409
    if requested_round_number < 1 or requested_round_number > 3:
        return jsonify({"ok": False, "message": "Cycle number must be 1, 2, or 3."}), 400

    cycle_config = CYCLE_DEFINITIONS[requested_round_number]
    rolled_grant_taka = roll_random_taka_thousand(
        cycle_config["grant_min_taka"],
        cycle_config["grant_max_taka"],
    )
    rolled_quota_taka = roll_random_taka_thousand(
        cycle_config["quota_min_taka"],
        cycle_config["quota_max_taka"],
    )

    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        # Step 1: Lock match row and ensure match exists
        lock_match_sql = (
            "SELECT match_id, status, treasury_total "
            "FROM GAME_MATCH "
            "WHERE match_id = %s "
            "FOR UPDATE"
        )
        database_cursor.execute(lock_match_sql, (match_id,))
        match_row = database_cursor.fetchone()
        if match_row is None:
            return jsonify({"ok": False, "message": "Match not found."}), 404
        if match_row["status"] == "FINISHED" or match_row["status"] == "ABORTED":
            return jsonify({"ok": False, "message": "Cannot start a cycle on a finished or aborted match."}), 409

        if requested_round_number > 1:
            database_cursor.execute("SELECT phase FROM ROUND WHERE match_id=%s AND round_no=1", (match_id,))
            first_round = database_cursor.fetchone()
            if first_round and first_round["phase"].startswith("VILLAGE_"):
                return jsonify(ok=False, message="Village quotas advance automatically."), 409

        # Prevent duplicate round creation
        duplicate_round_sql = (
            "SELECT round_no FROM ROUND WHERE match_id = %s AND round_no = %s"
        )
        database_cursor.execute(duplicate_round_sql, (match_id, requested_round_number))
        if database_cursor.fetchone() is not None:
            return jsonify({"ok": False, "message": "This quota cycle has already started."}), 409

        # Step 2: Insert the public works PROJECT record for this cycle
        insert_project_sql = (
            "INSERT INTO PROJECT (project_type, map_name, budget) "
            "VALUES (%s, 'Village_Map_corruption', %s)"
        )
        database_cursor.execute(
            insert_project_sql,
            (cycle_config["project_type"], rolled_grant_taka),
        )
        created_project_id = database_cursor.lastrowid

        # Step 3: Pick a non-repeating Daily Bulletin Event (Feature #11) and insert ROUND
        chosen_event = pick_unused_daily_event(database_cursor, match_id)
        initial_phase_name = "OPENING_20S_GRANT"
        if live_village:
            initial_phase_name = "VILLAGE_LOADING"
        insert_round_sql = (
            "INSERT INTO ROUND (match_id, round_no, project_id, phase, daily_event, outcome) "
            "VALUES (%s, %s, %s, %s, %s, NULL)"
        )
        database_cursor.execute(
            insert_round_sql,
            (
                match_id,
                requested_round_number,
                created_project_id,
                initial_phase_name,
                chosen_event["event_name"],
            ),
        )

        # Step 4: Update GAME_MATCH status to IN_PROGRESS and store the cycle's dynamic quota/treasury
        update_match_sql = (
            "UPDATE GAME_MATCH "
            "SET status = 'IN_PROGRESS', treasury_total = %s "
            "WHERE match_id = %s"
        )
        database_cursor.execute(update_match_sql, (rolled_quota_taka, match_id))

        # Step 5: Provision PLAYS rows for every seated player (assigning unique roles in Cycle 1,
        #         or carrying over exact cash/heat/expose_meter from round_no - 1 via subquery/JOIN!)
        if requested_round_number == 1:
            joined_players_sql = (
                "SELECT user_id, team_no "
                "FROM JOINS "
                "WHERE match_id = %s "
                "ORDER BY joined_at ASC"
            )
            database_cursor.execute(joined_players_sql, (match_id,))
            seated_players = database_cursor.fetchall()
            if live_village and (len(seated_players) != 5 or
                                 sorted(p["team_no"] for p in seated_players) != [1, 1, 1, 2, 2]):
                return jsonify(ok=False, message="Waiting for all five seats."), 409
            if len(seated_players) == 0:
                database_connection.rollback()
                return jsonify({"ok": False, "message": "Cannot start match with zero players."}), 400

            # Load the 5 canonical roles grouped by faction type (Syndicate vs Authority)
            roles_query_sql = "SELECT role_id, role_name, type FROM ROLE ORDER BY role_id ASC"
            database_cursor.execute(roles_query_sql)
            all_role_rows = database_cursor.fetchall()

            syndicate_roles = []
            authority_roles = []
            for i in range(len(all_role_rows)):
                role_item = all_role_rows[i]
                if role_item["type"] == "Syndicate":
                    syndicate_roles.append(role_item)
                else:
                    authority_roles.append(role_item)

            random.shuffle(syndicate_roles)
            random.shuffle(authority_roles)

            # Optional explicit role overrides (helpful for practice/demo testing)
            explicit_role_map = request_payload.get("role_assignments", {})
            if live_village:
                explicit_role_map = {}

            syndicate_cursor = 0
            authority_cursor = 0
            for i in range(len(seated_players)):
                player_entry = seated_players[i]
                seat_user_id = int(player_entry["user_id"])
                seat_team_no = int(player_entry["team_no"])

                assigned_role_row = None
                user_key_text = str(seat_user_id)
                if isinstance(explicit_role_map, dict) and user_key_text in explicit_role_map:
                    wanted_role_id = int(explicit_role_map[user_key_text])
                    for j in range(len(all_role_rows)):
                        if int(all_role_rows[j]["role_id"]) == wanted_role_id:
                            assigned_role_row = all_role_rows[j]
                            break

                if assigned_role_row is None:
                    if seat_team_no == 1 and syndicate_cursor < len(syndicate_roles):
                        assigned_role_row = syndicate_roles[syndicate_cursor]
                        syndicate_cursor = syndicate_cursor + 1
                    elif seat_team_no == 2 and authority_cursor < len(authority_roles):
                        assigned_role_row = authority_roles[authority_cursor]
                        authority_cursor = authority_cursor + 1
                    elif syndicate_cursor < len(syndicate_roles):
                        assigned_role_row = syndicate_roles[syndicate_cursor]
                        syndicate_cursor = syndicate_cursor + 1
                    else:
                        assigned_role_row = authority_roles[authority_cursor % len(authority_roles)]
                        authority_cursor = authority_cursor + 1

                # Starting cash per role: Politician receives the randomized Ministry Grant to split in 20s;
                # Wholesaler starts with 6,000 BDT trading float; Reporter starts with 2,500 BDT ferry fund;
                # Police starts with 1,500 BDT; Contractor starts at 0 waiting for Politician's bKash transfer!
                starting_pocket_cash = 0
                assigned_role_name = assigned_role_row["role_name"]
                if "Politician" in assigned_role_name and not live_village:
                    starting_pocket_cash = rolled_grant_taka
                elif "Wholesaler" in assigned_role_name:
                    starting_pocket_cash = 6000
                elif "Reporter" in assigned_role_name:
                    starting_pocket_cash = 2500
                elif "Police" in assigned_role_name:
                    starting_pocket_cash = 1500
                else:
                    starting_pocket_cash = 0

                insert_plays_sql = (
                    "INSERT INTO PLAYS "
                    "(user_id, match_id, round_no, role_id, pocket_cash, hidden_cash, heat, expose_meter) "
                    "VALUES (%s, %s, 1, %s, %s, 0, 0.00, 0.00)"
                )
                database_cursor.execute(
                    insert_plays_sql,
                    (seat_user_id, match_id, int(assigned_role_row["role_id"]), starting_pocket_cash),
                )
        else:
            # Carry over exact cash, hidden stash, heat & expose_meter from the previous cycle
            # using a subquery + INNER JOIN across ROUND, PLAYS, and ROLE
            previous_round_number = requested_round_number - 1
            carry_over_sql = (
                "SELECT "
                "    previous_play.user_id, "
                "    previous_play.role_id, "
                "    role_catalog.role_name, "
                "    previous_play.pocket_cash, "
                "    previous_play.hidden_cash, "
                "    previous_play.heat, "
                "    previous_play.expose_meter "
                "FROM PLAYS AS previous_play "
                "INNER JOIN ROUND AS previous_round "
                "    ON previous_play.match_id = previous_round.match_id "
                "    AND previous_play.round_no = previous_round.round_no "
                "INNER JOIN ROLE AS role_catalog "
                "    ON previous_play.role_id = role_catalog.role_id "
                "WHERE previous_play.match_id = %s "
                "  AND previous_play.round_no = ("
                "      SELECT MAX(inner_round.round_no) "
                "      FROM ROUND AS inner_round "
                "      WHERE inner_round.match_id = %s AND inner_round.round_no = %s"
                "  )"
            )
            database_cursor.execute(
                carry_over_sql,
                (match_id, match_id, previous_round_number),
            )
            carry_over_rows = database_cursor.fetchall()
            if len(carry_over_rows) == 0:
                database_connection.rollback()
                return jsonify({"ok": False, "message": "Previous cycle records not found for rollover."}), 400

            for i in range(len(carry_over_rows)):
                prev_item = carry_over_rows[i]
                next_pocket_cash = int(prev_item["pocket_cash"])
                # Fresh cycle Ministry Grant drops directly into the Chairman's pocket for the 20s phone split!
                if "Politician" in prev_item["role_name"]:
                    next_pocket_cash = next_pocket_cash + rolled_grant_taka

                insert_next_play_sql = (
                    "INSERT INTO PLAYS "
                    "(user_id, match_id, round_no, role_id, pocket_cash, hidden_cash, heat, expose_meter) "
                    "VALUES (%s, %s, %s, %s, %s, %s, %s, %s)"
                )
                database_cursor.execute(
                    insert_next_play_sql,
                    (
                        int(prev_item["user_id"]),
                        match_id,
                        requested_round_number,
                        int(prev_item["role_id"]),
                        next_pocket_cash,
                        int(prev_item["hidden_cash"]),
                        float(prev_item["heat"]),
                        float(prev_item["expose_meter"]),
                    ),
                )

        # Commit PROJECT + ROUND + GAME_MATCH + all PLAYS rows atomically
        database_connection.commit()

        return jsonify({
            "ok": True,
            "message": "Cycle " + str(requested_round_number) + " started!",
            "match_id": match_id,
            "round_no": requested_round_number,
            "project_id": created_project_id,
            "project_type": cycle_config["project_type"],
            "government_grant_taka": rolled_grant_taka,
            "syndicate_quota_taka": rolled_quota_taka,
            "phase": initial_phase_name,
            "daily_event": chosen_event,
        }), 201

    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not start match cycle.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 2 (Feature #6 & #8): Read live cycle state + Heat tiers via 3-table INNER JOIN + CASE WHEN
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/state", methods=["GET"])
def get_live_match_state(match_id):
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        latest_round_number = get_latest_round_number(database_cursor, match_id)
        if latest_round_number is None:
            return jsonify({"ok": False, "message": "Match has not started Cycle 1 yet."}), 404

        # 3-table INNER JOIN across GAME_MATCH -> ROUND -> PROJECT
        active_cycle_sql = (
            "SELECT "
            "    match_record.match_id, "
            "    match_record.join_code, "
            "    match_record.mode, "
            "    match_record.status, "
            "    match_record.treasury_total AS syndicate_quota_taka, "
            "    round_record.round_no, "
            "    round_record.phase, "
            "    round_record.daily_event, "
            "    round_record.outcome, "
            "    project_record.project_id, "
            "    project_record.project_type, "
            "    project_record.budget AS government_grant_taka "
            "FROM GAME_MATCH AS match_record "
            "INNER JOIN ROUND AS round_record "
            "    ON match_record.match_id = round_record.match_id "
            "INNER JOIN PROJECT AS project_record "
            "    ON round_record.project_id = project_record.project_id "
            "WHERE match_record.match_id = %s "
            "  AND round_record.round_no = %s"
        )
        database_cursor.execute(active_cycle_sql, (match_id, latest_round_number))
        active_cycle_row = database_cursor.fetchone()

        # Fetch all players' live cash, Heat tier (CASE WHEN), role, and team vault
        players_state_sql = (
            "SELECT "
            "    play_record.user_id, "
            "    player_profile.display_name, "
            "    role_catalog.role_id, "
            "    role_catalog.role_name, "
            "    role_catalog.type AS role_faction, "
            "    join_record.team_no, "
            "    team_record.team_name, "
            "    team_record.vault_cash, "
            "    play_record.pocket_cash, "
            "    play_record.hidden_cash, "
            "    play_record.heat, "
            "    play_record.expose_meter, "
            "    CASE "
            "        WHEN play_record.heat >= 85.00 THEN 'Most Wanted 85+' "
            "        WHEN play_record.heat >= 40.00 THEN 'Arrestable 40+' "
            "        WHEN play_record.heat >= 15.00 THEN 'Watched' "
            "        ELSE 'Clean' "
            "    END AS heat_tier "
            "FROM PLAYS AS play_record "
            "INNER JOIN PLAYER AS player_profile "
            "    ON play_record.user_id = player_profile.user_id "
            "INNER JOIN ROLE AS role_catalog "
            "    ON play_record.role_id = role_catalog.role_id "
            "INNER JOIN JOINS AS join_record "
            "    ON play_record.user_id = join_record.user_id "
            "    AND play_record.match_id = join_record.match_id "
            "LEFT JOIN TEAM AS team_record "
            "    ON join_record.match_id = team_record.match_id "
            "    AND join_record.team_no = team_record.team_no "
            "WHERE play_record.match_id = %s "
            "  AND play_record.round_no = %s "
            "ORDER BY join_record.team_no ASC, play_record.user_id ASC"
        )
        database_cursor.execute(players_state_sql, (match_id, latest_round_number))
        player_state_rows = database_cursor.fetchall()

        # Convert Decimal fields cleanly to floats for JSON responses
        for i in range(len(player_state_rows)):
            player_state_rows[i]["heat"] = float(player_state_rows[i]["heat"])
            player_state_rows[i]["expose_meter"] = float(player_state_rows[i]["expose_meter"])

        active_event_info = get_daily_event_details(active_cycle_row["daily_event"])
        active_warrants_list = get_active_warrants_for_match(match_id)

        return jsonify({
            "ok": True,
            "cycle": active_cycle_row,
            "daily_event_details": active_event_info,
            "players": player_state_rows,
            "active_snitch_warrants": active_warrants_list,
        }), 200

    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not fetch live match state.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# ==============================================================================
# FEATURE #7: PHYSICAL CORRUPTION ACTION & CIRCULAR ECONOMY LEDGER
# ==============================================================================
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/actions/commit", methods=["POST"])
def commit_corruption_action(match_id):
    request_payload = request.get_json(silent=True)
    if request_payload is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    initiator_user_id = request_payload.get("initiator_id")
    target_user_id = request_payload.get("target_id", initiator_user_id)
    action_type_text = str(request_payload.get("action_type", "")).strip().upper()
    cash_delta_taka = int(request_payload.get("cash_delta", 0))
    ledger_amount_taka = int(request_payload.get("amount", abs(cash_delta_taka)))
    heat_delta_value = float(request_payload.get("heat_delta", 0.0))
    expose_delta_value = float(request_payload.get("expose_delta", 0.0))
    action_succeeded = bool(request_payload.get("success", True))

    if initiator_user_id is None or len(action_type_text) == 0:
        return jsonify({"ok": False, "message": "initiator_id and action_type are required."}), 400

    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        current_round_number = get_latest_round_number(database_cursor, match_id)
        if current_round_number is None:
            return jsonify({"ok": False, "message": "No active cycle found for this match."}), 404

        # Apply the cycle's Daily Event Heat multiplier when gaining positive Heat
        event_query_sql = "SELECT daily_event FROM ROUND WHERE match_id = %s AND round_no = %s"
        database_cursor.execute(event_query_sql, (match_id, current_round_number))
        round_row = database_cursor.fetchone()
        event_details = get_daily_event_details(round_row["daily_event"])
        if heat_delta_value > 0.0:
            adjusted_heat_delta = round(heat_delta_value * float(event_details["heat_multiplier"]), 2)
        else:
            adjusted_heat_delta = round(heat_delta_value, 2)

        # Lock initiator's PLAYS row to check solvency if spending Taka (e.g. Ferry ticket or stall purchase)
        lock_play_sql = (
            "SELECT pocket_cash, hidden_cash, heat, expose_meter "
            "FROM PLAYS "
            "WHERE user_id = %s AND match_id = %s AND round_no = %s "
            "FOR UPDATE"
        )
        database_cursor.execute(
            lock_play_sql,
            (int(initiator_user_id), match_id, current_round_number),
        )
        play_row = database_cursor.fetchone()
        if play_row is None:
            return jsonify({"ok": False, "message": "Player is not active in this match cycle."}), 404

        current_pocket_cash = int(play_row["pocket_cash"])
        if cash_delta_taka < 0 and (current_pocket_cash + cash_delta_taka) < 0:
            database_connection.rollback()
            return jsonify({"ok": False, "message": "Not enough cash in pocket for this action."}), 400

        # Step 1: Insert immutable audit entry into ACTS
        insert_act_sql = (
            "INSERT INTO ACTS "
            "(initiator_id, target_id, match_id, round_no, action_type, amount, success, heat_delta) "
            "VALUES (%s, %s, %s, %s, %s, %s, %s, %s)"
        )
        database_cursor.execute(
            insert_act_sql,
            (
                int(initiator_user_id),
                int(target_user_id),
                match_id,
                current_round_number,
                action_type_text,
                ledger_amount_taka,
                action_succeeded,
                adjusted_heat_delta,
            ),
        )
        created_act_id = database_cursor.lastrowid

        # Step 2: Atomically update PLAYS cash, heat (0..100), and expose_meter (0..100)
        update_play_sql = (
            "UPDATE PLAYS "
            "SET pocket_cash = pocket_cash + %s, "
            "    heat = GREATEST(0.00, LEAST(100.00, heat + %s)), "
            "    expose_meter = GREATEST(0.00, LEAST(100.00, expose_meter + %s)) "
            "WHERE user_id = %s AND match_id = %s AND round_no = %s"
        )
        database_cursor.execute(
            update_play_sql,
            (
                cash_delta_taka,
                adjusted_heat_delta,
                expose_delta_value,
                int(initiator_user_id),
                match_id,
                current_round_number,
            ),
        )

        # Read updated snapshot to return cleanly to Godot HUD
        database_cursor.execute(
            "SELECT pocket_cash, hidden_cash, heat, expose_meter "
            "FROM PLAYS WHERE user_id = %s AND match_id = %s AND round_no = %s",
            (int(initiator_user_id), match_id, current_round_number),
        )
        updated_play_row = database_cursor.fetchone()
        database_connection.commit()

        return jsonify({
            "ok": True,
            "act_id": created_act_id,
            "action_type": action_type_text,
            "applied_heat_delta": adjusted_heat_delta,
            "pocket_cash": int(updated_play_row["pocket_cash"]),
            "hidden_cash": int(updated_play_row["hidden_cash"]),
            "heat": float(updated_play_row["heat"]),
            "expose_meter": float(updated_play_row["expose_meter"]),
        }), 201

    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not record action.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 4 (Feature #7): Per-match scam breakdown (3-table INNER JOIN + GROUP BY action_type)
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/actions/summary", methods=["GET"])
def get_match_actions_summary(match_id):
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        summary_sql = (
            "SELECT "
            "    act_log.action_type, "
            "    role_catalog.role_name AS primary_role, "
            "    COUNT(*) AS total_uses, "
            "    SUM(act_log.amount) AS total_taka_moved, "
            "    ROUND(AVG(act_log.heat_delta), 2) AS average_heat_delta "
            "FROM ACTS AS act_log "
            "INNER JOIN PLAYS AS play_record "
            "    ON act_log.initiator_id = play_record.user_id "
            "    AND act_log.match_id = play_record.match_id "
            "    AND act_log.round_no = play_record.round_no "
            "INNER JOIN ROLE AS role_catalog "
            "    ON play_record.role_id = role_catalog.role_id "
            "WHERE act_log.match_id = %s "
            "GROUP BY act_log.action_type, role_catalog.role_name "
            "ORDER BY total_taka_moved DESC, total_uses DESC"
        )
        database_cursor.execute(summary_sql, (match_id,))
        summary_rows = database_cursor.fetchall()

        for i in range(len(summary_rows)):
            summary_rows[i]["total_taka_moved"] = int(summary_rows[i]["total_taka_moved"])
            summary_rows[i]["average_heat_delta"] = float(summary_rows[i]["average_heat_delta"])

        return jsonify({
            "ok": True,
            "match_id": match_id,
            "action_breakdown": summary_rows,
        }), 200

    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not load match action summary.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# ==============================================================================
# FEATURE #8: 40-SECOND SNITCH WARRANT, TASER ARREST, 10S PISTOL CHASE & REPEAT OFFENDERS
# ==============================================================================
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/snitch", methods=["POST"])
def submit_snitch_and_issue_40s_warrant(match_id):
    request_payload = request.get_json(silent=True)
    if request_payload is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    snitcher_user_id = request_payload.get("initiator_id")
    suspect_user_id = request_payload.get("target_id")
    snitch_action_type = str(request_payload.get("action_type", "SNITCH_WARRANT_ALERT")).strip().upper()
    heat_spike_value = float(request_payload.get("heat_spike", 35.0))

    if snitcher_user_id is None or suspect_user_id is None:
        return jsonify({"ok": False, "message": "initiator_id and target_id are required."}), 400

    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        current_round_number = get_latest_round_number(database_cursor, match_id)
        if current_round_number is None:
            return jsonify({"ok": False, "message": "No active cycle found for this match."}), 404

        # Step 1: Instantly raise the suspect's Heat to at least 45.00 so Police can legally Tase & Jail!
        update_suspect_heat_sql = (
            "UPDATE PLAYS "
            "SET heat = LEAST(100.00, GREATEST(45.00, heat + %s)), "
            "    expose_meter = LEAST(100.00, expose_meter + 25.00) "
            "WHERE user_id = %s AND match_id = %s AND round_no = %s"
        )
        database_cursor.execute(
            update_suspect_heat_sql,
            (heat_spike_value, int(suspect_user_id), match_id, current_round_number),
        )

        # Step 2: Log the snitch event in ACTS
        insert_snitch_act_sql = (
            "INSERT INTO ACTS "
            "(initiator_id, target_id, match_id, round_no, action_type, amount, success, heat_delta) "
            "VALUES (%s, %s, %s, %s, %s, 0, TRUE, %s)"
        )
        database_cursor.execute(
            insert_snitch_act_sql,
            (
                int(snitcher_user_id),
                int(suspect_user_id),
                match_id,
                current_round_number,
                snitch_action_type,
                heat_spike_value,
            ),
        )

        # Step 3: Fetch suspect display name & Police user_id so BOTH receive instant Phone notifications!
        suspect_name_sql = "SELECT display_name FROM PLAYER WHERE user_id = %s"
        database_cursor.execute(suspect_name_sql, (int(suspect_user_id),))
        suspect_profile = database_cursor.fetchone()
        suspect_display_name = "Suspect"
        if suspect_profile is not None:
            suspect_display_name = suspect_profile["display_name"]

        find_police_sql = (
            "SELECT play_record.user_id "
            "FROM PLAYS AS play_record "
            "INNER JOIN ROLE AS role_catalog "
            "    ON play_record.role_id = role_catalog.role_id "
            "WHERE play_record.match_id = %s "
            "  AND play_record.round_no = %s "
            "  AND role_catalog.role_name LIKE '%Police%' "
            "LIMIT 1"
        )
        database_cursor.execute(find_police_sql, (match_id, current_round_number))
        police_row = database_cursor.fetchone()

        insert_notification_sql = (
            "INSERT INTO NOTIFICATION (user_id, title_text, message_text, is_read) "
            "VALUES (%s, %s, %s, FALSE)"
        )
        # Alert the suspect's phone immediately so their Heat warning pulses!
        database_cursor.execute(
            insert_notification_sql,
            (
                int(suspect_user_id),
                "PHONE ALERT: YOU WERE SNITCHED!",
                "Someone tipped off the Thana OC! Police have 40s to tase and jail you—stay hidden!",
            ),
        )
        # Alert the Police Officer's phone with the 40-second Taser Capture Warrant!
        if police_row is not None:
            database_cursor.execute(
                insert_notification_sql,
                (
                    int(police_row["user_id"]),
                    "40s CAPTURE WARRANT!",
                    "Snitch tip on " + suspect_display_name + "! Tase and lock them in Thana Jail within 40 seconds!",
                ),
            )

        database_connection.commit()

        # Register the live 40-second warrant timer for Godot HUD polling
        now_epoch = time.time()
        new_warrant_record = {
            "target_user_id": int(suspect_user_id),
            "target_name": suspect_display_name,
            "snitcher_user_id": int(snitcher_user_id),
            "issued_at_epoch": now_epoch,
            "expires_at_epoch": now_epoch + SNITCH_WARRANT_DURATION_SECONDS,
            "duration_seconds": SNITCH_WARRANT_DURATION_SECONDS,
        }
        current_list = get_active_warrants_for_match(match_id)
        current_list.append(new_warrant_record)
        ACTIVE_SNITCH_WARRANTS[match_id] = current_list

        return jsonify({
            "ok": True,
            "message": "Snitch alert sent! Police have 40 seconds to capture the suspect.",
            "warrant": new_warrant_record,
        }), 201

    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not submit snitch alert.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 6 (Feature #8): Atomic Police Taser Arrest / 10s Pistol Takedown / Reporter Photo Bust
#                       with Repeat-Offender Escalation (45% / 70% / 100% confiscation + 25/40/55s Jail!)
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/arrest", methods=["POST"])
def execute_arrest_or_photo_bust(match_id):
    request_payload = request.get_json(silent=True)
    if request_payload is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    officer_or_reporter_id = request_payload.get("initiator_id")
    target_suspect_id = request_payload.get("target_id")
    bust_action_type = str(request_payload.get("action_type", "POLICE_TASER_ARREST")).strip().upper()
    is_double_bust = bool(request_payload.get("double_bust", False))

    if officer_or_reporter_id is None or target_suspect_id is None:
        return jsonify({"ok": False, "message": "initiator_id and target_id are required."}), 400

    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        current_round_number = get_latest_round_number(database_cursor, match_id)
        if current_round_number is None:
            return jsonify({"ok": False, "message": "No active cycle found for this match."}), 404

        # Step 1: Lock target suspect's PLAYS row
        lock_target_sql = (
            "SELECT play_record.pocket_cash, play_record.heat, player_profile.display_name "
            "FROM PLAYS AS play_record "
            "INNER JOIN PLAYER AS player_profile "
            "    ON play_record.user_id = player_profile.user_id "
            "WHERE play_record.user_id = %s "
            "  AND play_record.match_id = %s "
            "  AND play_record.round_no = %s "
            "FOR UPDATE"
        )
        database_cursor.execute(
            lock_target_sql,
            (int(target_suspect_id), match_id, current_round_number),
        )
        target_row = database_cursor.fetchone()
        if target_row is None:
            return jsonify({"ok": False, "message": "Target player not active in this cycle."}), 404

        target_heat_value = float(target_row["heat"])
        target_pocket_cash = int(target_row["pocket_cash"])
        target_display_name = target_row["display_name"]

        # Verify arrest legality for Police Taser / Jail arrest (Heat >= 40 OR active 40s Snitch Warrant!)
        active_warrants = get_active_warrants_for_match(match_id)
        has_active_warrant = False
        for i in range(len(active_warrants)):
            if int(active_warrants[i]["target_user_id"]) == int(target_suspect_id):
                has_active_warrant = True
                break

        is_police_arrest = (
            bust_action_type == "POLICE_TASER_ARREST"
            or bust_action_type == "POLICE_ARREST_JAIL"
        )
        if is_police_arrest and target_heat_value < 40.0 and not has_active_warrant:
            database_connection.rollback()
            return jsonify({
                "ok": False,
                "message": "Suspect Heat is below 40 and no active 40s Warrant exists!",
            }), 400

        # Step 2: Count prior arrests/busts in this match (Repeat-Offender SQL Query!)
        repeat_count_sql = (
            "SELECT COUNT(*) AS prior_bust_count "
            "FROM ACTS "
            "WHERE target_id = %s "
            "  AND match_id = %s "
            "  AND action_type IN ("
            "      'POLICE_TASER_ARREST', 'POLICE_ARREST_JAIL', 'POLICE_SHOOT_ARREST', "
            "      'REPORTER_PHOTO_BUST', 'POLICE_LEAK_BUST'"
            "  ) "
            "  AND success = TRUE"
        )
        database_cursor.execute(repeat_count_sql, (int(target_suspect_id), match_id))
        repeat_row = database_cursor.fetchone()
        offense_number = int(repeat_row["prior_bust_count"]) + 1

        # Escalate confiscation percentage & Thana Jail duration by offense count (1st / 2nd / 3rd+)
        if offense_number == 1:
            confiscation_rate = 0.45
            jail_duration_seconds = 25
            minimum_penalty_taka = 10000
        elif offense_number == 2:
            confiscation_rate = 0.70
            jail_duration_seconds = 40
            minimum_penalty_taka = 18000
        else:
            confiscation_rate = 1.00
            jail_duration_seconds = 55
            minimum_penalty_taka = 26000

        seized_cash_taka = int(round(target_pocket_cash * confiscation_rate))
        if is_double_bust:
            seized_cash_taka = min(target_pocket_cash, seized_cash_taka * 2)
        authority_credit_taka = max(seized_cash_taka, minimum_penalty_taka)
        if is_double_bust:
            authority_credit_taka = authority_credit_taka * 2

        # Assign a clean B22B cell slot (0..3) based on offense history so prisoners never overlap
        assigned_jail_cell_slot = (int(target_suspect_id) + offense_number - 1) % 4

        # Step 3: Confiscate suspect's vulnerable Pocket Cash & cool Heat after serving bust
        update_suspect_sql = (
            "UPDATE PLAYS "
            "SET pocket_cash = GREATEST(0, pocket_cash - %s), "
            "    heat = GREATEST(0.00, heat - 30.00), "
            "    expose_meter = LEAST(100.00, expose_meter + 20.00) "
            "WHERE user_id = %s AND match_id = %s AND round_no = %s"
        )
        database_cursor.execute(
            update_suspect_sql,
            (seized_cash_taka, int(target_suspect_id), match_id, current_round_number),
        )

        # Step 4: Credit Village Authorities (team_no = 2) vault_cash with seized/exposed Taka
        credit_authorities_sql = (
            "UPDATE TEAM "
            "SET vault_cash = vault_cash + %s "
            "WHERE match_id = %s AND team_no = 2"
        )
        database_cursor.execute(credit_authorities_sql, (authority_credit_taka, match_id))

        # Step 5: Record permanent audit row inside ACTS
        insert_bust_act_sql = (
            "INSERT INTO ACTS "
            "(initiator_id, target_id, match_id, round_no, action_type, amount, success, heat_delta) "
            "VALUES (%s, %s, %s, %s, %s, %s, TRUE, -30.00)"
        )
        database_cursor.execute(
            insert_bust_act_sql,
            (
                int(officer_or_reporter_id),
                int(target_suspect_id),
                match_id,
                current_round_number,
                bust_action_type,
                seized_cash_taka,
            ),
        )
        created_bust_act_id = database_cursor.lastrowid

        # Step 6: Push Breaking News / Jail Lockup alert into NOTIFICATION
        alert_title_text = "LOCKED IN THANA JAIL! (Offense #" + str(offense_number) + ")"
        alert_body_text = (
            target_display_name + " was caught (" + bust_action_type + ")! "
            + str(seized_cash_taka) + " BDT confiscated; "
            + str(jail_duration_seconds) + "s lockup unless bribed."
        )
        insert_alert_sql = (
            "INSERT INTO NOTIFICATION (user_id, title_text, message_text, is_read) "
            "VALUES (%s, %s, %s, FALSE)"
        )
        database_cursor.execute(
            insert_alert_sql,
            (int(target_suspect_id), alert_title_text, alert_body_text),
        )

        database_connection.commit()

        # Clear any fulfilled 40-second warrant for this captured suspect
        remaining_warrants = []
        for i in range(len(active_warrants)):
            if int(active_warrants[i]["target_user_id"]) != int(target_suspect_id):
                remaining_warrants.append(active_warrants[i])
        ACTIVE_SNITCH_WARRANTS[match_id] = remaining_warrants

        return jsonify({
            "ok": True,
            "act_id": created_bust_act_id,
            "action_type": bust_action_type,
            "target_user_id": int(target_suspect_id),
            "target_name": target_display_name,
            "offense_number": offense_number,
            "confiscation_rate": confiscation_rate,
            "seized_pocket_cash_taka": seized_cash_taka,
            "authority_score_credit_taka": authority_credit_taka,
            "jail_duration_seconds": jail_duration_seconds,
            "jail_cell_slot": assigned_jail_cell_slot,
        }), 201

    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not execute arrest or bust.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 7 (Feature #8): Bust & Heat Tier Summary via INNER JOIN + COUNT + SUM + CASE WHEN
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/busts/summary", methods=["GET"])
def get_match_busts_summary(match_id):
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        busts_summary_sql = (
            "SELECT "
            "    suspect_player.user_id, "
            "    suspect_player.display_name, "
            "    COUNT(act_log.act_id) AS total_times_caught, "
            "    COALESCE(SUM(act_log.amount), 0) AS total_taka_confiscated "
            "FROM PLAYER AS suspect_player "
            "INNER JOIN JOINS AS join_record "
            "    ON suspect_player.user_id = join_record.user_id "
            "LEFT JOIN ACTS AS act_log "
            "    ON act_log.target_id = suspect_player.user_id "
            "    AND act_log.match_id = join_record.match_id "
            "    AND act_log.action_type IN ("
            "        'POLICE_TASER_ARREST', 'POLICE_ARREST_JAIL', 'POLICE_SHOOT_ARREST', "
            "        'REPORTER_PHOTO_BUST', 'POLICE_LEAK_BUST'"
            "    ) "
            "    AND act_log.success = TRUE "
            "WHERE join_record.match_id = %s "
            "GROUP BY suspect_player.user_id, suspect_player.display_name "
            "ORDER BY total_times_caught DESC, total_taka_confiscated DESC"
        )
        database_cursor.execute(busts_summary_sql, (match_id,))
        bust_rows = database_cursor.fetchall()

        for i in range(len(bust_rows)):
            bust_rows[i]["total_taka_confiscated"] = int(bust_rows[i]["total_taka_confiscated"])

        return jsonify({
            "ok": True,
            "match_id": match_id,
            "bust_summary": bust_rows,
        }), 200

    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not load bust summary.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# ==============================================================================
# FEATURE #9: THREE-TIER CASH SECURITY, HIDDEN STASHES & SYNDICATE VAULT (10% FEE)
# ==============================================================================
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/cash/transfer", methods=["POST"])
def transfer_cash_to_stash_or_vault(match_id):
    request_payload = request.get_json(silent=True)
    if request_payload is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    player_user_id = request_payload.get("user_id")
    transfer_mode = str(request_payload.get("transfer_type", "STASH_BANK")).strip().upper()
    transfer_amount_taka = int(request_payload.get("amount", 0))

    if player_user_id is None or transfer_amount_taka <= 0:
        return jsonify({"ok": False, "message": "Valid user_id and positive Taka amount are required."}), 400
    if transfer_mode != "STASH_BANK" and transfer_mode != "VAULT_LAUNDER":
        return jsonify({"ok": False, "message": "transfer_type must be STASH_BANK or VAULT_LAUNDER."}), 400

    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        current_round_number = get_latest_round_number(database_cursor, match_id)
        if current_round_number is None:
            return jsonify({"ok": False, "message": "No active cycle found."}), 404

        # Step 1: Lock PLAYS row and verify pocket_cash >= transfer_amount_taka
        lock_balance_sql = (
            "SELECT play_record.pocket_cash, play_record.hidden_cash, join_record.team_no "
            "FROM PLAYS AS play_record "
            "INNER JOIN JOINS AS join_record "
            "    ON play_record.user_id = join_record.user_id "
            "    AND play_record.match_id = join_record.match_id "
            "WHERE play_record.user_id = %s "
            "  AND play_record.match_id = %s "
            "  AND play_record.round_no = %s "
            "FOR UPDATE"
        )
        database_cursor.execute(
            lock_balance_sql,
            (int(player_user_id), match_id, current_round_number),
        )
        balance_row = database_cursor.fetchone()
        if balance_row is None:
            return jsonify({"ok": False, "message": "Player not active in this match cycle."}), 404

        available_pocket_cash = int(balance_row["pocket_cash"])
        player_team_number = int(balance_row["team_no"])
        if available_pocket_cash < transfer_amount_taka:
            database_connection.rollback()
            return jsonify({"ok": False, "message": "Insufficient pocket cash for this transfer."}), 400

        # Step 2: Execute either Hidden Stash deposit (0% fee) OR Syndicate Quota Vault (10% laundering fee)
        fee_deducted_taka = 0
        net_credited_taka = transfer_amount_taka

        if transfer_mode == "STASH_BANK":
            stash_sql = (
                "UPDATE PLAYS "
                "SET pocket_cash = pocket_cash - %s, "
                "    hidden_cash = hidden_cash + %s "
                "WHERE user_id = %s AND match_id = %s AND round_no = %s"
            )
            database_cursor.execute(
                stash_sql,
                (
                    transfer_amount_taka,
                    transfer_amount_taka,
                    int(player_user_id),
                    match_id,
                    current_round_number,
                ),
            )
        else:
            fee_deducted_taka = int(round(transfer_amount_taka * VAULT_LAUNDERING_FEE_RATE))
            net_credited_taka = transfer_amount_taka - fee_deducted_taka

            deduct_pocket_sql = (
                "UPDATE PLAYS "
                "SET pocket_cash = pocket_cash - %s "
                "WHERE user_id = %s AND match_id = %s AND round_no = %s"
            )
            database_cursor.execute(
                deduct_pocket_sql,
                (transfer_amount_taka, int(player_user_id), match_id, current_round_number),
            )

            credit_vault_sql = (
                "UPDATE TEAM "
                "SET vault_cash = vault_cash + %s "
                "WHERE match_id = %s AND team_no = %s"
            )
            database_cursor.execute(
                credit_vault_sql,
                (net_credited_taka, match_id, player_team_number),
            )

        # Step 3: Insert immutable transfer audit log into ACTS
        insert_transfer_act_sql = (
            "INSERT INTO ACTS "
            "(initiator_id, target_id, match_id, round_no, action_type, amount, success, heat_delta) "
            "VALUES (%s, %s, %s, %s, %s, %s, TRUE, 0.00)"
        )
        database_cursor.execute(
            insert_transfer_act_sql,
            (
                int(player_user_id),
                int(player_user_id),
                match_id,
                current_round_number,
                transfer_mode,
                net_credited_taka,
            ),
        )
        database_connection.commit()

        return jsonify({
            "ok": True,
            "transfer_type": transfer_mode,
            "gross_amount_taka": transfer_amount_taka,
            "laundering_fee_taka": fee_deducted_taka,
            "net_credited_taka": net_credited_taka,
        }), 200

    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not complete cash transfer.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 9 (Feature #9): Compare Corruption Syndicate vs Village Authorities Wealth via GROUP BY + SUM
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/wealth/comparison", methods=["GET"])
def get_team_wealth_comparison(match_id):
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        current_round_number = get_latest_round_number(database_cursor, match_id)
        if current_round_number is None:
            return jsonify({"ok": False, "message": "No active cycle found."}), 404

        wealth_query_sql = (
            "SELECT "
            "    team_record.team_no, "
            "    team_record.team_name, "
            "    MAX(team_record.vault_cash) AS vault_cash_taka, "
            "    COALESCE(SUM(play_record.pocket_cash), 0) AS total_pocket_cash_taka, "
            "    COALESCE(SUM(play_record.hidden_cash), 0) AS total_hidden_cash_taka "
            "FROM TEAM AS team_record "
            "INNER JOIN JOINS AS join_record "
            "    ON team_record.match_id = join_record.match_id "
            "    AND team_record.team_no = join_record.team_no "
            "INNER JOIN PLAYS AS play_record "
            "    ON join_record.user_id = play_record.user_id "
            "    AND join_record.match_id = play_record.match_id "
            "    AND play_record.round_no = %s "
            "WHERE team_record.match_id = %s "
            "GROUP BY team_record.team_no, team_record.team_name "
            "ORDER BY team_record.team_no ASC"
        )
        database_cursor.execute(wealth_query_sql, (current_round_number, match_id))
        wealth_rows = database_cursor.fetchall()

        for i in range(len(wealth_rows)):
            wealth_rows[i]["vault_cash_taka"] = int(wealth_rows[i]["vault_cash_taka"])
            wealth_rows[i]["total_pocket_cash_taka"] = int(wealth_rows[i]["total_pocket_cash_taka"])
            wealth_rows[i]["total_hidden_cash_taka"] = int(wealth_rows[i]["total_hidden_cash_taka"])

        return jsonify({
            "ok": True,
            "match_id": match_id,
            "round_no": current_round_number,
            "teams": wealth_rows,
        }), 200

    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not load wealth comparison.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# ==============================================================================
# FEATURE #10: INTER-PLAYER TRANSFERS, MIDDLEMAN BAMBOO, GUSH BRIBES & SCANDAL FEED
# ==============================================================================
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/interactions/transfer", methods=["POST"])
def execute_inter_player_interaction(match_id):
    request_payload = request.get_json(silent=True)
    if request_payload is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    sender_user_id = request_payload.get("initiator_id")
    receiver_user_id = request_payload.get("target_id")
    interaction_type = str(request_payload.get("action_type", "CONTRACT_BKASH")).strip().upper()
    transfer_amount_taka = int(request_payload.get("amount", 0))
    sender_heat_delta = float(request_payload.get("initiator_heat_delta", 0.0))
    receiver_heat_delta = float(request_payload.get("target_heat_delta", 0.0))

    if sender_user_id is None or receiver_user_id is None or transfer_amount_taka <= 0:
        return jsonify({"ok": False, "message": "initiator_id, target_id, and positive amount are required."}), 400
    if int(sender_user_id) == int(receiver_user_id):
        return jsonify({"ok": False, "message": "Sender and receiver must be two different players."}), 400

    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        current_round_number = get_latest_round_number(database_cursor, match_id)
        if current_round_number is None:
            return jsonify({"ok": False, "message": "No active cycle found."}), 404

        # Lock sender row to prevent race-condition overdrafts
        lock_sender_sql = (
            "SELECT pocket_cash "
            "FROM PLAYS "
            "WHERE user_id = %s AND match_id = %s AND round_no = %s "
            "FOR UPDATE"
        )
        database_cursor.execute(
            lock_sender_sql,
            (int(sender_user_id), match_id, current_round_number),
        )
        sender_row = database_cursor.fetchone()
        if sender_row is None:
            return jsonify({"ok": False, "message": "Sender not active in this match cycle."}), 404
        if int(sender_row["pocket_cash"]) < transfer_amount_taka:
            database_connection.rollback()
            return jsonify({"ok": False, "message": "Not enough pocket cash for this transfer or bribe."}), 400

        # Step 1: Debit sender's pocket cash & update sender Heat
        debit_sender_sql = (
            "UPDATE PLAYS "
            "SET pocket_cash = pocket_cash - %s, "
            "    heat = GREATEST(0.00, LEAST(100.00, heat + %s)) "
            "WHERE user_id = %s AND match_id = %s AND round_no = %s"
        )
        database_cursor.execute(
            debit_sender_sql,
            (transfer_amount_taka, sender_heat_delta, int(sender_user_id), match_id, current_round_number),
        )

        # Step 2: Credit receiver's pocket cash & update receiver Heat (e.g. corrupt Police taking Gush!)
        credit_receiver_sql = (
            "UPDATE PLAYS "
            "SET pocket_cash = pocket_cash + %s, "
            "    heat = GREATEST(0.00, LEAST(100.00, heat + %s)) "
            "WHERE user_id = %s AND match_id = %s AND round_no = %s"
        )
        database_cursor.execute(
            credit_receiver_sql,
            (transfer_amount_taka, receiver_heat_delta, int(receiver_user_id), match_id, current_round_number),
        )

        # If this is the opening 20s Chairman -> Contractor bKash split, move phase to ACTIVE_CYCLE!
        if interaction_type == "CONTRACT_BKASH":
            advance_phase_sql = (
                "UPDATE ROUND SET phase = 'ACTIVE_CYCLE' "
                "WHERE match_id = %s AND round_no = %s AND phase = 'OPENING_20S_GRANT'"
            )
            database_cursor.execute(advance_phase_sql, (match_id, current_round_number))

        # Step 3: Insert linked inter-player record into ACTS
        insert_interaction_sql = (
            "INSERT INTO ACTS "
            "(initiator_id, target_id, match_id, round_no, action_type, amount, success, heat_delta) "
            "VALUES (%s, %s, %s, %s, %s, %s, TRUE, %s)"
        )
        database_cursor.execute(
            insert_interaction_sql,
            (
                int(sender_user_id),
                int(receiver_user_id),
                match_id,
                current_round_number,
                interaction_type,
                transfer_amount_taka,
                sender_heat_delta + receiver_heat_delta,
            ),
        )
        created_act_id = database_cursor.lastrowid

        # Step 4: Send phone notification to receiver
        phone_message = (
            "Received " + str(transfer_amount_taka) + " BDT (" + interaction_type + ")."
        )
        if interaction_type == "POLICE_GUSH_BRIBE":
            phone_message = (
                "Prisoner paid " + str(transfer_amount_taka)
                + " BDT Gush bribe! Gate unlocked—10s Pistol Chase window active!"
            )
        insert_notify_sql = (
            "INSERT INTO NOTIFICATION (user_id, title_text, message_text, is_read) "
            "VALUES (%s, %s, %s, FALSE)"
        )
        database_cursor.execute(
            insert_notify_sql,
            (int(receiver_user_id), "PHONE TRANSFER: " + interaction_type, phone_message),
        )

        database_connection.commit()

        triggers_pistol_chase = (interaction_type == "POLICE_GUSH_BRIBE")
        pistol_chase_duration_seconds = 0.0
        if triggers_pistol_chase:
            pistol_chase_duration_seconds = 10.0

        return jsonify({
            "ok": True,
            "act_id": created_act_id,
            "action_type": interaction_type,
            "amount_taka": transfer_amount_taka,
            "triggers_10s_pistol_chase": triggers_pistol_chase,
            "pistol_chase_seconds": pistol_chase_duration_seconds,
        }), 201

    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not execute player transfer.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 11 (Feature #10): Chronological match scandal feed via DUAL SELF-REFERENCING JOIN on PLAYER!
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/interactions/feed", methods=["GET"])
def get_match_scandal_feed(match_id):
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        scandal_feed_sql = (
            "SELECT "
            "    act_log.act_id, "
            "    act_log.round_no, "
            "    act_log.action_type, "
            "    act_log.amount, "
            "    act_log.success, "
            "    act_log.heat_delta, "
            "    act_log.created_at, "
            "    initiator_player.user_id AS initiator_id, "
            "    initiator_player.display_name AS initiator_name, "
            "    target_player.user_id AS target_id, "
            "    target_player.display_name AS target_name "
            "FROM ACTS AS act_log "
            "INNER JOIN PLAYER AS initiator_player "
            "    ON act_log.initiator_id = initiator_player.user_id "
            "INNER JOIN PLAYER AS target_player "
            "    ON act_log.target_id = target_player.user_id "
            "WHERE act_log.match_id = %s "
            "ORDER BY act_log.created_at DESC, act_log.act_id DESC "
            "LIMIT 50"
        )
        database_cursor.execute(scandal_feed_sql, (match_id,))
        feed_rows = database_cursor.fetchall()

        for i in range(len(feed_rows)):
            feed_rows[i]["heat_delta"] = float(feed_rows[i]["heat_delta"])

        return jsonify({
            "ok": True,
            "match_id": match_id,
            "scandal_feed": feed_rows,
        }), 200

    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not load match scandal feed.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# ==============================================================================
# FEATURE #11: DAILY BULLETIN NON-REPEATING RANDOM CYCLE EVENT MANAGEMENT
# ==============================================================================
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/events/roll", methods=["POST"])
def reroll_cycle_daily_event(match_id):
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        current_round_number = get_latest_round_number(database_cursor, match_id)
        if current_round_number is None:
            return jsonify({"ok": False, "message": "No active cycle found."}), 404

        chosen_event = pick_unused_daily_event(database_cursor, match_id)
        update_event_sql = (
            "UPDATE ROUND "
            "SET daily_event = %s "
            "WHERE match_id = %s AND round_no = %s"
        )
        database_cursor.execute(
            update_event_sql,
            (chosen_event["event_name"], match_id, current_round_number),
        )
        database_connection.commit()

        return jsonify({
            "ok": True,
            "match_id": match_id,
            "round_no": current_round_number,
            "daily_event": chosen_event,
        }), 200

    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not roll Daily Bulletin event.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 13 (Feature #11): Match event timeline via 3-table INNER JOIN (ROUND -> GAME_MATCH -> PROJECT)
@match_gameplay_blueprint.route("/api/matches/<int:match_id>/events/timeline", methods=["GET"])
def get_match_events_timeline(match_id):
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        timeline_sql = (
            "SELECT "
            "    round_record.round_no, "
            "    round_record.phase, "
            "    round_record.daily_event, "
            "    round_record.outcome, "
            "    project_record.project_type, "
            "    project_record.budget AS government_grant_taka, "
            "    match_record.status AS match_status, "
            "    match_record.treasury_total AS active_quota_taka "
            "FROM ROUND AS round_record "
            "INNER JOIN GAME_MATCH AS match_record "
            "    ON round_record.match_id = match_record.match_id "
            "INNER JOIN PROJECT AS project_record "
            "    ON round_record.project_id = project_record.project_id "
            "WHERE round_record.match_id = %s "
            "ORDER BY round_record.round_no ASC"
        )
        database_cursor.execute(timeline_sql, (match_id,))
        timeline_rows = database_cursor.fetchall()

        for i in range(len(timeline_rows)):
            event_meta = get_daily_event_details(timeline_rows[i]["daily_event"])
            timeline_rows[i]["event_modifiers"] = event_meta

        return jsonify({
            "ok": True,
            "match_id": match_id,
            "timeline": timeline_rows,
        }), 200

    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not load match event timeline.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)
