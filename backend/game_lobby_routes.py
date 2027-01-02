# =============================================================================
# File: backend/game_lobby_routes.py
# Purpose: Match Lobby & Room Management (Create room, Join room by code,
#          List open rooms, View room roster, and Leave room).
# Tables Used: GAME_MATCH, TEAM, JOINS, PLAYER, USER
# =============================================================================

import random
from flask import Blueprint, jsonify, request

from database_connection import (
    open_database_connection,
    open_dictionary_cursor,
    close_database_resources,
)

game_lobby_blueprint = Blueprint("game_lobby", __name__)

# Room rules: 5 players total (3 Syndicate on Team 1 + 2 Authorities on Team 2)
MAXIMUM_VILLAGE_PLAYERS = 5
SYNDICATE_TEAM_NUMBER = 1
AUTHORITIES_TEAM_NUMBER = 2
SYNDICATE_SEAT_LIMIT = 3
AUTHORITIES_SEAT_LIMIT = 2
DEFAULT_STARTING_TREASURY_TAKA = 158000


# Build a random 6-letter room code like "ZFMPCS"
def generate_room_join_code():
    letters = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    code = ""
    for _ in range(6):
        code = code + random.choice(letters)
    return code


# Make sure the random room code is not already used in GAME_MATCH
def generate_unique_room_join_code(cursor):
    for _ in range(20):
        candidate = generate_room_join_code()
        cursor.execute("SELECT match_id FROM GAME_MATCH WHERE join_code = %s", (candidate,))
        if cursor.fetchone() is None:
            return candidate
    return generate_room_join_code() + str(random.randint(10, 99))


# Get all players currently seated in one match room
def fetch_match_roster_rows(cursor, match_id):
    cursor.execute(
        """
        SELECT
            GAME_MATCH.match_id,
            GAME_MATCH.join_code,
            GAME_MATCH.mode,
            GAME_MATCH.status,
            GAME_MATCH.treasury_total,
            JOINS.user_id,
            JOINS.team_no,
            JOINS.final_score,
            JOINS.final_rank,
            PLAYER.display_name,
            USER.username,
            TEAM.team_name,
            TEAM.vault_cash
        FROM GAME_MATCH
        INNER JOIN JOINS
            ON GAME_MATCH.match_id = JOINS.match_id
        INNER JOIN PLAYER
            ON JOINS.user_id = PLAYER.user_id
        INNER JOIN USER
            ON PLAYER.user_id = USER.user_id
        LEFT JOIN TEAM
            ON JOINS.match_id = TEAM.match_id
           AND JOINS.team_no = TEAM.team_no
        WHERE GAME_MATCH.match_id = %s
        ORDER BY JOINS.joined_at ASC
        """,
        (match_id,),
    )
    return cursor.fetchall()


# Pick an open team seat (max 3 on Team 1 Syndicate, max 2 on Team 2 Authorities)
def choose_balanced_team_number(cursor, match_id, requested_team):
    cursor.execute(
        """
        SELECT team_no, COUNT(*) AS member_count
        FROM JOINS
        WHERE match_id = %s
        GROUP BY team_no
        """,
        (match_id,),
    )
    rows = cursor.fetchall()

    syndicate_count = 0
    authorities_count = 0
    for row in rows:
        if int(row["team_no"]) == SYNDICATE_TEAM_NUMBER:
            syndicate_count = int(row["member_count"])
        elif int(row["team_no"]) == AUTHORITIES_TEAM_NUMBER:
            authorities_count = int(row["member_count"])

    if (syndicate_count + authorities_count) >= MAXIMUM_VILLAGE_PLAYERS:
        return None

    # Give the player their requested team if a seat is open
    if requested_team == SYNDICATE_TEAM_NUMBER and syndicate_count < SYNDICATE_SEAT_LIMIT:
        return SYNDICATE_TEAM_NUMBER
    if requested_team == AUTHORITIES_TEAM_NUMBER and authorities_count < AUTHORITIES_SEAT_LIMIT:
        return AUTHORITIES_TEAM_NUMBER

    # Otherwise place them automatically to keep teams balanced
    if syndicate_count < SYNDICATE_SEAT_LIMIT and syndicate_count <= authorities_count:
        return SYNDICATE_TEAM_NUMBER
    if authorities_count < AUTHORITIES_SEAT_LIMIT:
        return AUTHORITIES_TEAM_NUMBER
    if syndicate_count < SYNDICATE_SEAT_LIMIT:
        return SYNDICATE_TEAM_NUMBER
    return None


# -----------------------------------------------------------------------------
# ROUTE 1: Create a new game room (PRIVATE_ROOM or PUBLIC_RANDOM)
# -----------------------------------------------------------------------------
@game_lobby_blueprint.route("/api/matches/create", methods=["POST"])
def create_village_match_lobby():
    data = request.get_json(silent=True)
    if data is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    host_user_id = data.get("user_id")
    room_mode = str(data.get("mode", "PRIVATE_ROOM")).strip().upper()
    preferred_team = int(data.get("team_no", SYNDICATE_TEAM_NUMBER))

    if host_user_id is None:
        return jsonify({"ok": False, "message": "A valid player account is required to host a room."}), 400
    if room_mode not in ("PRIVATE_ROOM", "PUBLIC_RANDOM"):
        return jsonify({"ok": False, "message": "Room mode must be PRIVATE_ROOM or PUBLIC_RANDOM."}), 400

    assigned_team = AUTHORITIES_TEAM_NUMBER if preferred_team == AUTHORITIES_TEAM_NUMBER else SYNDICATE_TEAM_NUMBER

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        # Check player exists
        cursor.execute("SELECT user_id FROM PLAYER WHERE user_id = %s", (int(host_user_id),))
        if cursor.fetchone() is None:
            return jsonify({"ok": False, "message": "Player profile not found."}), 404

        # Create match row
        join_code = generate_unique_room_join_code(cursor)
        cursor.execute(
            """
            INSERT INTO GAME_MATCH (join_code, mode, status, treasury_total)
            VALUES (%s, %s, 'LOBBY', %s)
            """,
            (join_code, room_mode, DEFAULT_STARTING_TREASURY_TAKA),
        )
        match_id = int(cursor.lastrowid)

        # Create both teams for this match
        cursor.execute(
            "INSERT INTO TEAM (match_id, team_no, team_name, vault_cash) VALUES (%s, %s, %s, 0)",
            (match_id, SYNDICATE_TEAM_NUMBER, "Corruption Syndicate"),
        )
        cursor.execute(
            "INSERT INTO TEAM (match_id, team_no, team_name, vault_cash) VALUES (%s, %s, %s, 0)",
            (match_id, AUTHORITIES_TEAM_NUMBER, "Village Authorities"),
        )

        # Seat the host in JOINS
        cursor.execute(
            """
            INSERT INTO JOINS (user_id, match_id, team_no, final_score, final_rank)
            VALUES (%s, %s, %s, 0, 0)
            """,
            (int(host_user_id), match_id, assigned_team),
        )

        connection.commit()

        roster = fetch_match_roster_rows(cursor, match_id)
        return jsonify({
            "ok": True,
            "message": "Village room created successfully.",
            "match_id": match_id,
            "join_code": join_code,
            "mode": room_mode,
            "status": "LOBBY",
            "player_count": len(roster),
            "max_players": MAXIMUM_VILLAGE_PLAYERS,
            "roster": roster,
        }), 201

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not create village room right now.",
            "detail": str(err),
        }), 500
    finally:
        close_database_resources(cursor, connection)


# -----------------------------------------------------------------------------
# ROUTE 2: Join an existing room by code OR join an open public room
# -----------------------------------------------------------------------------
@game_lobby_blueprint.route("/api/matches/join", methods=["POST"])
def join_village_match_lobby():
    data = request.get_json(silent=True)
    if data is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    joining_user_id = data.get("user_id")
    join_code = str(data.get("join_code", "")).strip().upper()
    requested_team = int(data.get("team_no", 0))

    if joining_user_id is None:
        return jsonify({"ok": False, "message": "A valid player account is required to join a room."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("SELECT user_id FROM PLAYER WHERE user_id = %s", (int(joining_user_id),))
        if cursor.fetchone() is None:
            return jsonify({"ok": False, "message": "Player profile not found."}), 404

        # Find the target match
        if join_code != "":
            cursor.execute(
                "SELECT match_id, join_code, mode, status FROM GAME_MATCH WHERE join_code = %s",
                (join_code,),
            )
            match_row = cursor.fetchone()
            if match_row is None:
                return jsonify({"ok": False, "message": "Room code not found. Double-check the code."}), 404
            if match_row["status"] != "LOBBY":
                return jsonify({"ok": False, "message": "This village match has already started or ended."}), 409
        else:
            cursor.execute(
                """
                SELECT
                    GAME_MATCH.match_id,
                    GAME_MATCH.join_code,
                    GAME_MATCH.mode,
                    GAME_MATCH.status,
                    COUNT(JOINS.user_id) AS current_players
                FROM GAME_MATCH
                LEFT JOIN JOINS
                    ON GAME_MATCH.match_id = JOINS.match_id
                WHERE GAME_MATCH.mode = 'PUBLIC_RANDOM'
                  AND GAME_MATCH.status = 'LOBBY'
                GROUP BY GAME_MATCH.match_id, GAME_MATCH.join_code, GAME_MATCH.mode, GAME_MATCH.status
                HAVING COUNT(JOINS.user_id) < %s
                ORDER BY current_players DESC, GAME_MATCH.started_at ASC
                LIMIT 1
                """,
                (MAXIMUM_VILLAGE_PLAYERS,),
            )
            match_row = cursor.fetchone()
            if match_row is None:
                return jsonify({"ok": False, "message": "No open public rooms available right now. Host a new one!"}), 404

        match_id = int(match_row["match_id"])

        # If player is already seated in this room, just return the current roster
        cursor.execute(
            "SELECT user_id, team_no FROM JOINS WHERE match_id = %s AND user_id = %s",
            (match_id, int(joining_user_id)),
        )
        already_in = cursor.fetchone()
        if already_in is not None:
            roster = fetch_match_roster_rows(cursor, match_id)
            return jsonify({
                "ok": True,
                "message": "Already seated in this village room.",
                "match_id": match_id,
                "join_code": match_row["join_code"],
                "team_no": int(already_in["team_no"]),
                "player_count": len(roster),
                "max_players": MAXIMUM_VILLAGE_PLAYERS,
                "roster": roster,
            }), 200

        # Check room capacity (max 5 players) and pick a team seat
        chosen_team = choose_balanced_team_number(cursor, match_id, requested_team)
        if chosen_team is None:
            return jsonify({"ok": False, "message": "This village room is already full (5/5 players)."}), 409

        cursor.execute(
            """
            INSERT INTO JOINS (user_id, match_id, team_no, final_score, final_rank)
            VALUES (%s, %s, %s, 0, 0)
            """,
            (int(joining_user_id), match_id, chosen_team),
        )
        connection.commit()

        roster = fetch_match_roster_rows(cursor, match_id)
        return jsonify({
            "ok": True,
            "message": "Joined village room successfully.",
            "match_id": match_id,
            "join_code": match_row["join_code"],
            "team_no": chosen_team,
            "player_count": len(roster),
            "max_players": MAXIMUM_VILLAGE_PLAYERS,
            "roster": roster,
        }), 200

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not join village room right now.",
            "detail": str(err),
        }), 500
    finally:
        close_database_resources(cursor, connection)


# -----------------------------------------------------------------------------
# ROUTE 3: List open PUBLIC_RANDOM rooms waiting for players
# -----------------------------------------------------------------------------
@game_lobby_blueprint.route("/api/matches/open", methods=["GET"])
def list_open_public_lobbies():
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT
                GAME_MATCH.match_id,
                GAME_MATCH.join_code,
                GAME_MATCH.mode,
                GAME_MATCH.status,
                GAME_MATCH.started_at,
                COUNT(JOINS.user_id) AS player_count
            FROM GAME_MATCH
            LEFT JOIN JOINS
                ON GAME_MATCH.match_id = JOINS.match_id
            WHERE GAME_MATCH.mode = 'PUBLIC_RANDOM'
              AND GAME_MATCH.status = 'LOBBY'
            GROUP BY
                GAME_MATCH.match_id, GAME_MATCH.join_code,
                GAME_MATCH.mode, GAME_MATCH.status, GAME_MATCH.started_at
            HAVING COUNT(JOINS.user_id) < %s
            ORDER BY player_count DESC, GAME_MATCH.started_at DESC
            """,
            (MAXIMUM_VILLAGE_PLAYERS,),
        )
        open_lobbies = cursor.fetchall()

        return jsonify({
            "ok": True,
            "open_lobbies": open_lobbies,
            "max_players": MAXIMUM_VILLAGE_PLAYERS,
        }), 200

    except Exception as err:
        return jsonify({
            "ok": False,
            "message": "Could not fetch open village rooms.",
            "detail": str(err),
        }), 500
    finally:
        close_database_resources(cursor, connection)


# -----------------------------------------------------------------------------
# ROUTE 4: Get the list of players inside one room
# -----------------------------------------------------------------------------
@game_lobby_blueprint.route("/api/matches/<int:match_id>/roster", methods=["GET"])
def get_village_match_roster(match_id):
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT match_id, join_code, mode, status, treasury_total, started_at
            FROM GAME_MATCH
            WHERE match_id = %s
            """,
            (match_id,),
        )
        match_header = cursor.fetchone()
        if match_header is None:
            return jsonify({"ok": False, "message": "Village room not found."}), 404

        roster = fetch_match_roster_rows(cursor, match_id)
        return jsonify({
            "ok": True,
            "match": match_header,
            "player_count": len(roster),
            "max_players": MAXIMUM_VILLAGE_PLAYERS,
            "roster": roster,
        }), 200

    except Exception as err:
        return jsonify({
            "ok": False,
            "message": "Could not load village room roster.",
            "detail": str(err),
        }), 500
    finally:
        close_database_resources(cursor, connection)


# -----------------------------------------------------------------------------
# ROUTE 5: Leave a lobby room (marks room ABORTED if the last player leaves)
# -----------------------------------------------------------------------------
@game_lobby_blueprint.route("/api/matches/<int:match_id>/leave", methods=["POST"])
def leave_village_match_lobby(match_id):
    data = request.get_json(silent=True)
    if data is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    leaving_user_id = data.get("user_id")
    if leaving_user_id is None:
        return jsonify({"ok": False, "message": "Player user_id is required."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("SELECT status FROM GAME_MATCH WHERE match_id = %s", (match_id,))
        match_row = cursor.fetchone()
        if match_row is None:
            return jsonify({"ok": False, "message": "Village room not found."}), 404
        if match_row["status"] != "LOBBY":
            return jsonify({"ok": False, "message": "Cannot leave lobby after the match has started."}), 409

        cursor.execute(
            "DELETE FROM JOINS WHERE match_id = %s AND user_id = %s",
            (match_id, int(leaving_user_id)),
        )

        cursor.execute("SELECT COUNT(*) AS remaining_count FROM JOINS WHERE match_id = %s", (match_id,))
        remaining_players = int(cursor.fetchone()["remaining_count"])
        if remaining_players == 0:
            cursor.execute("UPDATE GAME_MATCH SET status = 'ABORTED' WHERE match_id = %s", (match_id,))

        connection.commit()
        return jsonify({
            "ok": True,
            "message": "Left village room cleanly.",
            "remaining_players": remaining_players,
        }), 200

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not leave village room.",
            "detail": str(err),
        }), 500
    finally:
        close_database_resources(cursor, connection)
