# File: backend/game_lobby_routes.py
# Purpose: Official CSE370 Feature #4 — Multiplayer Match Lobby, Single-Village Private/Public
#          Rooms, Join-Code Roster, Seat-Cap Guard & Team Balancing (Syndicate vs Authorities).
# Tables Used: GAME_MATCH, TEAM, JOINS, PLAYER, USER
# Rule: Uses raw parameterized MySQL SQL via mysql-connector-python ONLY (strictly NO ORM!).

import random
import string
from flask import Blueprint, jsonify, request
from database_connection import (
    open_database_connection,
    open_dictionary_cursor,
    close_database_resources,
)

game_lobby_blueprint = Blueprint("game_lobby", __name__)

# Single-village room constants (3 Corruption Syndicate + 2 Village Authorities = 5 seats max)
MAXIMUM_VILLAGE_PLAYERS = 5
SYNDICATE_TEAM_NUMBER = 1
AUTHORITIES_TEAM_NUMBER = 2
SYNDICATE_SEAT_LIMIT = 3
AUTHORITIES_SEAT_LIMIT = 2
DEFAULT_STARTING_TREASURY_TAKA = 158000


# Generate a friendly 6-character uppercase alphanumeric room join code (no confusing O/0/I/1)
def generate_room_join_code():
    allowed_characters = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    code_characters = []
    for i in range(6):
        chosen_character = random.choice(allowed_characters)
        code_characters.append(chosen_character)
    return "".join(code_characters)


# Ensure the generated join code does not already exist inside GAME_MATCH
def generate_unique_room_join_code(database_cursor):
    for i in range(20):
        candidate_code = generate_room_join_code()
        check_code_sql = "SELECT match_id FROM GAME_MATCH WHERE join_code = %s"
        database_cursor.execute(check_code_sql, (candidate_code,))
        existing_row = database_cursor.fetchone()
        if existing_row is None:
            return candidate_code
    # Fallback 8-character code if somehow all 20 attempts collided
    fallback_suffix = "".join(random.choices(string.ascii_uppercase + string.digits, k=8))
    return fallback_suffix


# Fetch full live roster for a match using a 4-table INNER JOIN + LEFT JOIN TEAM
def fetch_match_roster_rows(database_cursor, match_id):
    roster_query_sql = (
        "SELECT "
        "    match_record.match_id, "
        "    match_record.join_code, "
        "    match_record.mode, "
        "    match_record.status, "
        "    match_record.treasury_total, "
        "    join_record.user_id, "
        "    join_record.team_no, "
        "    join_record.final_score, "
        "    join_record.final_rank, "
        "    player_profile.display_name, "
        "    user_account.username, "
        "    team_record.team_name, "
        "    team_record.vault_cash "
        "FROM GAME_MATCH AS match_record "
        "INNER JOIN JOINS AS join_record "
        "    ON match_record.match_id = join_record.match_id "
        "INNER JOIN PLAYER AS player_profile "
        "    ON join_record.user_id = player_profile.user_id "
        "INNER JOIN USER AS user_account "
        "    ON player_profile.user_id = user_account.user_id "
        "LEFT JOIN TEAM AS team_record "
        "    ON join_record.match_id = team_record.match_id "
        "    AND join_record.team_no = team_record.team_no "
        "WHERE match_record.match_id = %s "
        "ORDER BY join_record.joined_at ASC"
    )
    database_cursor.execute(roster_query_sql, (match_id,))
    roster_rows = database_cursor.fetchall()
    return roster_rows


# Pick the next open side (Syndicate up to 3 seats, Village Authorities up to 2 seats)
def choose_balanced_team_number(database_cursor, match_id, requested_team_number):
    team_count_sql = (
        "SELECT team_no, COUNT(*) AS member_count "
        "FROM JOINS "
        "WHERE match_id = %s "
        "GROUP BY team_no"
    )
    database_cursor.execute(team_count_sql, (match_id,))
    grouped_rows = database_cursor.fetchall()

    syndicate_count = 0
    authorities_count = 0
    for i in range(len(grouped_rows)):
        row_item = grouped_rows[i]
        if int(row_item["team_no"]) == SYNDICATE_TEAM_NUMBER:
            syndicate_count = int(row_item["member_count"])
        elif int(row_item["team_no"]) == AUTHORITIES_TEAM_NUMBER:
            authorities_count = int(row_item["member_count"])

    total_current_players = syndicate_count + authorities_count
    if total_current_players >= MAXIMUM_VILLAGE_PLAYERS:
        return None

    # Honor explicit team choice when a seat is still available on that side
    if requested_team_number == SYNDICATE_TEAM_NUMBER and syndicate_count < SYNDICATE_SEAT_LIMIT:
        return SYNDICATE_TEAM_NUMBER
    if requested_team_number == AUTHORITIES_TEAM_NUMBER and authorities_count < AUTHORITIES_SEAT_LIMIT:
        return AUTHORITIES_TEAM_NUMBER

    # Otherwise assign automatically to keep 3 Syndicate vs 2 Authorities balanced
    if syndicate_count < SYNDICATE_SEAT_LIMIT and syndicate_count <= authorities_count:
        return SYNDICATE_TEAM_NUMBER
    if authorities_count < AUTHORITIES_SEAT_LIMIT:
        return AUTHORITIES_TEAM_NUMBER
    if syndicate_count < SYNDICATE_SEAT_LIMIT:
        return SYNDICATE_TEAM_NUMBER
    return None


# Route 1 (Feature #4): Create a new single-village lobby (PRIVATE_ROOM or PUBLIC_RANDOM)
@game_lobby_blueprint.route("/api/matches/create", methods=["POST"])
def create_village_match_lobby():
    request_payload = request.get_json(silent=True)
    if request_payload is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    host_user_id = request_payload.get("user_id")
    room_mode = str(request_payload.get("mode", "PRIVATE_ROOM")).strip().upper()
    preferred_team_number = request_payload.get("team_no", SYNDICATE_TEAM_NUMBER)

    if host_user_id is None:
        return jsonify({"ok": False, "message": "A valid player account is required to host a room."}), 400
    if room_mode != "PRIVATE_ROOM" and room_mode != "PUBLIC_RANDOM":
        return jsonify({"ok": False, "message": "Room mode must be PRIVATE_ROOM or PUBLIC_RANDOM."}), 400

    if int(preferred_team_number) == AUTHORITIES_TEAM_NUMBER:
        assigned_team_number = AUTHORITIES_TEAM_NUMBER
    else:
        assigned_team_number = SYNDICATE_TEAM_NUMBER

    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        # Step 1: Confirm the hosting user has an existing PLAYER profile
        check_player_sql = "SELECT user_id, display_name FROM PLAYER WHERE user_id = %s"
        database_cursor.execute(check_player_sql, (int(host_user_id),))
        host_player_row = database_cursor.fetchone()
        if host_player_row is None:
            return jsonify({"ok": False, "message": "Player profile not found."}), 404

        # Step 2: Generate a unique 6-character join code and insert GAME_MATCH
        unique_join_code = generate_unique_room_join_code(database_cursor)
        insert_match_sql = (
            "INSERT INTO GAME_MATCH (join_code, mode, status, treasury_total) "
            "VALUES (%s, %s, 'LOBBY', %s)"
        )
        database_cursor.execute(
            insert_match_sql,
            (unique_join_code, room_mode, DEFAULT_STARTING_TREASURY_TAKA),
        )
        created_match_id = database_cursor.lastrowid

        # Step 3: Initialize both single-village factions inside TEAM (weak entity of GAME_MATCH)
        insert_team_sql = (
            "INSERT INTO TEAM (match_id, team_no, team_name, vault_cash) "
            "VALUES (%s, %s, %s, 0)"
        )
        database_cursor.execute(
            insert_team_sql,
            (created_match_id, SYNDICATE_TEAM_NUMBER, "Corruption Syndicate"),
        )
        database_cursor.execute(
            insert_team_sql,
            (created_match_id, AUTHORITIES_TEAM_NUMBER, "Village Authorities"),
        )

        # Step 4: Seat the room host into JOINS
        insert_host_join_sql = (
            "INSERT INTO JOINS (user_id, match_id, team_no, final_score, final_rank) "
            "VALUES (%s, %s, %s, 0, 0)"
        )
        database_cursor.execute(
            insert_host_join_sql,
            (int(host_user_id), created_match_id, assigned_team_number),
        )

        # Commit all 4 inserts atomically so partial lobbies can never exist
        database_connection.commit()

        roster_rows = fetch_match_roster_rows(database_cursor, created_match_id)
        return jsonify({
            "ok": True,
            "message": "Village room created successfully.",
            "match_id": created_match_id,
            "join_code": unique_join_code,
            "mode": room_mode,
            "status": "LOBBY",
            "player_count": len(roster_rows),
            "max_players": MAXIMUM_VILLAGE_PLAYERS,
            "roster": roster_rows,
        }), 201

    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not create village room right now.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 2 (Feature #4): Join a PRIVATE_ROOM by join_code OR auto-match into an open PUBLIC_RANDOM lobby
@game_lobby_blueprint.route("/api/matches/join", methods=["POST"])
def join_village_match_lobby():
    request_payload = request.get_json(silent=True)
    if request_payload is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    joining_user_id = request_payload.get("user_id")
    requested_join_code = str(request_payload.get("join_code", "")).strip().upper()
    requested_team_number = request_payload.get("team_no", 0)

    if joining_user_id is None:
        return jsonify({"ok": False, "message": "A valid player account is required to join a room."}), 400

    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        # Step 1: Verify player exists inside PLAYER
        verify_player_sql = "SELECT user_id, display_name FROM PLAYER WHERE user_id = %s"
        database_cursor.execute(verify_player_sql, (int(joining_user_id),))
        player_row = database_cursor.fetchone()
        if player_row is None:
            return jsonify({"ok": False, "message": "Player profile not found."}), 404

        # Step 2: Locate the target LOBBY match (either exact join_code or open PUBLIC_RANDOM room)
        target_match_row = None
        if len(requested_join_code) > 0:
            find_by_code_sql = (
                "SELECT match_id, join_code, mode, status "
                "FROM GAME_MATCH "
                "WHERE join_code = %s "
                "FOR UPDATE"
            )
            database_cursor.execute(find_by_code_sql, (requested_join_code,))
            target_match_row = database_cursor.fetchone()
            if target_match_row is None:
                return jsonify({"ok": False, "message": "Room code not found. Double-check the code."}), 404
            if target_match_row["status"] != "LOBBY":
                return jsonify({"ok": False, "message": "This village match has already started or ended."}), 409
        else:
            # Find an open PUBLIC_RANDOM lobby that has fewer than 5 players
            find_public_sql = (
                "SELECT match_record.match_id, match_record.join_code, match_record.mode, match_record.status, "
                "       COUNT(join_record.user_id) AS current_players "
                "FROM GAME_MATCH AS match_record "
                "LEFT JOIN JOINS AS join_record "
                "    ON match_record.match_id = join_record.match_id "
                "WHERE match_record.mode = 'PUBLIC_RANDOM' "
                "  AND match_record.status = 'LOBBY' "
                "GROUP BY match_record.match_id, match_record.join_code, match_record.mode, match_record.status "
                "HAVING COUNT(join_record.user_id) < %s "
                "ORDER BY current_players DESC, match_record.started_at ASC "
                "LIMIT 1"
            )
            database_cursor.execute(find_public_sql, (MAXIMUM_VILLAGE_PLAYERS,))
            target_match_row = database_cursor.fetchone()
            if target_match_row is None:
                return jsonify({"ok": False, "message": "No open public rooms available right now. Host a new one!"}), 404

        target_match_id = int(target_match_row["match_id"])

        # Step 3: Duplicate-join guard using NOT EXISTS semantics
        duplicate_check_sql = (
            "SELECT user_id, team_no "
            "FROM JOINS "
            "WHERE match_id = %s AND user_id = %s"
        )
        database_cursor.execute(duplicate_check_sql, (target_match_id, int(joining_user_id)))
        already_joined_row = database_cursor.fetchone()
        if already_joined_row is not None:
            roster_rows = fetch_match_roster_rows(database_cursor, target_match_id)
            return jsonify({
                "ok": True,
                "message": "Already seated in this village room.",
                "match_id": target_match_id,
                "join_code": target_match_row["join_code"],
                "team_no": int(already_joined_row["team_no"]),
                "player_count": len(roster_rows),
                "max_players": MAXIMUM_VILLAGE_PLAYERS,
                "roster": roster_rows,
            }), 200

        # Step 4: Enforce 5-seat cap & Syndicate/Authorities seat balance via COUNT + GROUP BY
        chosen_team_number = choose_balanced_team_number(
            database_cursor,
            target_match_id,
            int(requested_team_number),
        )
        if chosen_team_number is None:
            return jsonify({"ok": False, "message": "This village room is already full (5/5 players)."}), 409

        # Step 5: Insert player into JOINS atomically
        insert_join_sql = (
            "INSERT INTO JOINS (user_id, match_id, team_no, final_score, final_rank) "
            "VALUES (%s, %s, %s, 0, 0)"
        )
        database_cursor.execute(
            insert_join_sql,
            (int(joining_user_id), target_match_id, chosen_team_number),
        )
        database_connection.commit()

        roster_rows = fetch_match_roster_rows(database_cursor, target_match_id)
        return jsonify({
            "ok": True,
            "message": "Joined village room successfully.",
            "match_id": target_match_id,
            "join_code": target_match_row["join_code"],
            "team_no": chosen_team_number,
            "player_count": len(roster_rows),
            "max_players": MAXIMUM_VILLAGE_PLAYERS,
            "roster": roster_rows,
        }), 200

    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not join village room right now.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 3 (Feature #4): List open PUBLIC_RANDOM lobbies waiting for players
@game_lobby_blueprint.route("/api/matches/open", methods=["GET"])
def list_open_public_lobbies():
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        open_lobbies_sql = (
            "SELECT "
            "    match_record.match_id, "
            "    match_record.join_code, "
            "    match_record.mode, "
            "    match_record.status, "
            "    match_record.started_at, "
            "    COUNT(join_record.user_id) AS player_count "
            "FROM GAME_MATCH AS match_record "
            "LEFT JOIN JOINS AS join_record "
            "    ON match_record.match_id = join_record.match_id "
            "WHERE match_record.mode = 'PUBLIC_RANDOM' "
            "  AND match_record.status = 'LOBBY' "
            "GROUP BY match_record.match_id, match_record.join_code, match_record.mode, "
            "         match_record.status, match_record.started_at "
            "HAVING COUNT(join_record.user_id) < %s "
            "ORDER BY player_count DESC, match_record.started_at DESC"
        )
        database_cursor.execute(open_lobbies_sql, (MAXIMUM_VILLAGE_PLAYERS,))
        open_lobby_rows = database_cursor.fetchall()

        return jsonify({
            "ok": True,
            "open_lobbies": open_lobby_rows,
            "max_players": MAXIMUM_VILLAGE_PLAYERS,
        }), 200

    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not fetch open village rooms.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 4 (Feature #4): Fetch live room roster (4-table INNER JOIN + LEFT JOIN TEAM)
@game_lobby_blueprint.route("/api/matches/<int:match_id>/roster", methods=["GET"])
def get_village_match_roster(match_id):
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        match_check_sql = (
            "SELECT match_id, join_code, mode, status, treasury_total, started_at "
            "FROM GAME_MATCH "
            "WHERE match_id = %s"
        )
        database_cursor.execute(match_check_sql, (match_id,))
        match_header_row = database_cursor.fetchone()
        if match_header_row is None:
            return jsonify({"ok": False, "message": "Village room not found."}), 404

        roster_rows = fetch_match_roster_rows(database_cursor, match_id)
        return jsonify({
            "ok": True,
            "match": match_header_row,
            "player_count": len(roster_rows),
            "max_players": MAXIMUM_VILLAGE_PLAYERS,
            "roster": roster_rows,
        }), 200

    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not load village room roster.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# Route 5 (Feature #4): Leave a LOBBY room cleanly (aborts room if last player leaves)
@game_lobby_blueprint.route("/api/matches/<int:match_id>/leave", methods=["POST"])
def leave_village_match_lobby(match_id):
    request_payload = request.get_json(silent=True)
    if request_payload is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    leaving_user_id = request_payload.get("user_id")
    if leaving_user_id is None:
        return jsonify({"ok": False, "message": "Player user_id is required."}), 400

    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        # Only allow removing seats while the room is still in LOBBY
        status_query_sql = "SELECT status FROM GAME_MATCH WHERE match_id = %s FOR UPDATE"
        database_cursor.execute(status_query_sql, (match_id,))
        match_row = database_cursor.fetchone()
        if match_row is None:
            return jsonify({"ok": False, "message": "Village room not found."}), 404
        if match_row["status"] != "LOBBY":
            return jsonify({"ok": False, "message": "Cannot leave lobby after the match has started."}), 409

        delete_join_sql = "DELETE FROM JOINS WHERE match_id = %s AND user_id = %s"
        database_cursor.execute(delete_join_sql, (match_id, int(leaving_user_id)))

        # Check remaining player count; mark room ABORTED if now empty
        count_remaining_sql = "SELECT COUNT(*) AS remaining_count FROM JOINS WHERE match_id = %s"
        database_cursor.execute(count_remaining_sql, (match_id,))
        remaining_row = database_cursor.fetchone()
        remaining_players = int(remaining_row["remaining_count"])
        if remaining_players == 0:
            abort_empty_sql = "UPDATE GAME_MATCH SET status = 'ABORTED' WHERE match_id = %s"
            database_cursor.execute(abort_empty_sql, (match_id,))

        database_connection.commit()
        return jsonify({
            "ok": True,
            "message": "Left village room cleanly.",
            "remaining_players": remaining_players,
        }), 200

    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not leave village room.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)
