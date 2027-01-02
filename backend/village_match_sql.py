# =============================================================================
# File: backend/village_match_sql.py
# Purpose: Reads and writes live 3D village match state between Python and MySQL.
# Tables Used: GAME_MATCH, ROUND, PROJECT, PLAYS, PLAYER, ROLE, JOINS, TEAM, ACTS
# =============================================================================

import time
from flask import jsonify, request

from database_connection import (
    open_database_connection,
    open_dictionary_cursor,
    close_database_resources,
)
from village_match_rules import VillageRound, Refused

# Small in-memory dictionary for sub-second event timing & zone labels while a match is running
recent_event_details = {}


# Simple helper function used for sorting players by rank (replaces lambda)
def rank_sort_key(player):
    return (player["final_rank"], player["user_id"])


# Load the match header, current round, and project budget from MySQL
def read_cycle(cursor, match_id):
    cursor.execute(
        """
        SELECT match_id, status, join_code, mode, treasury_total AS syndicate_quota_taka
        FROM GAME_MATCH
        WHERE match_id = %s
        """,
        (match_id,),
    )
    cycle = cursor.fetchone()
    if cycle is None:
        return None

    cursor.execute(
        """
        SELECT
            ROUND.round_no,
            ROUND.phase,
            ROUND.outcome,
            ROUND.daily_event,
            PROJECT.project_id,
            PROJECT.project_type,
            PROJECT.budget AS government_grant_taka
        FROM ROUND
        INNER JOIN PROJECT ON PROJECT.project_id = ROUND.project_id
        WHERE ROUND.match_id = %s
        ORDER BY ROUND.round_no DESC
        LIMIT 1
        """,
        (match_id,),
    )
    current = cursor.fetchone()
    if current is None or not str(current["phase"]).startswith("VILLAGE_"):
        return None

    # Read Round 1 opening budget separately (simple query instead of self-joining ROUND!)
    cursor.execute(
        """
        SELECT PROJECT.budget AS opening_budget
        FROM ROUND
        INNER JOIN PROJECT ON PROJECT.project_id = ROUND.project_id
        WHERE ROUND.match_id = %s AND ROUND.round_no = 1
        LIMIT 1
        """,
        (match_id,),
    )
    opening = cursor.fetchone()
    if opening is not None:
        current["opening_budget"] = opening["opening_budget"]
    else:
        current["opening_budget"] = current["government_grant_taka"]

    cycle.update(current)
    return cycle


# Load all 5 players seated in the active match round
def read_players(cursor, cycle):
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
            PLAYS.expose_meter,
            JOINS.final_rank,
            JOINS.final_score
        FROM PLAYS
        INNER JOIN PLAYER ON PLAYER.user_id = PLAYS.user_id
        INNER JOIN ROLE ON ROLE.role_id = PLAYS.role_id
        INNER JOIN JOINS ON JOINS.user_id = PLAYS.user_id AND JOINS.match_id = PLAYS.match_id
        INNER JOIN TEAM ON TEAM.match_id = JOINS.match_id AND TEAM.team_no = JOINS.team_no
        WHERE PLAYS.match_id = %s AND PLAYS.round_no = %s
        ORDER BY JOINS.team_no ASC, PLAYS.user_id ASC
        """,
        (cycle["match_id"], cycle["round_no"]),
    )
    return cursor.fetchall()


# Load past gameplay actions for this match from ACTS
def read_events(cursor, match_id):
    cursor.execute(
        """
        SELECT
            act_id AS id,
            initiator_id AS actor,
            target_id AS target,
            action_type AS kind,
            amount,
            UNIX_TIMESTAMP(created_at) AS at_sec
        FROM ACTS
        WHERE match_id = %s AND success = TRUE
        ORDER BY act_id ASC
        """,
        (match_id,),
    )
    events = cursor.fetchall()

    for event in events:
        event["at"] = float(event["at_sec"])
        del event["at_sec"]
        saved = recent_event_details.get((match_id, event["id"]))
        if saved is not None:
            event.update(saved)

    return events


# Save newly happened actions, player money/heat, team vaults, and round phase to MySQL
def write_actions(cursor, game):
    match_id = game.cycle["match_id"]
    round_no = game.cycle["round_no"]

    for event in game.pending:
        cursor.execute(
            """
            INSERT INTO ACTS
                (match_id, round_no, initiator_id, target_id, action_type, amount, success, heat_delta, created_at)
            VALUES (%s, %s, %s, %s, %s, %s, TRUE, %s, FROM_UNIXTIME(%s))
            """,
            (
                match_id,
                round_no,
                event["actor"],
                event["target"],
                event["kind"],
                event["amount"],
                event["heat"],
                int(event["at"]),
            ),
        )
        event["id"] = cursor.lastrowid

        # Remember sub-second timing & zone name for active match polling
        extra_info = {}
        if "at" in event:
            extra_info["at"] = event["at"]
        if "zone" in event:
            extra_info["zone"] = event["zone"]
        if "npc" in event:
            extra_info["npc"] = event["npc"]
        recent_event_details[(match_id, event["id"])] = extra_info

        if len(recent_event_details) > 4000:
            recent_event_details.clear()

        if event["kind"] == "VILLAGE_START":
            cursor.execute(
                "UPDATE GAME_MATCH SET started_at = FROM_UNIXTIME(%s) WHERE match_id = %s",
                (int(game.start), match_id),
            )

    for player in game.seats.values():
        cursor.execute(
            """
            UPDATE PLAYS
            SET pocket_cash = %s, hidden_cash = %s, heat = %s, expose_meter = %s
            WHERE match_id = %s AND round_no = %s AND user_id = %s
            """,
            (
                player["pocket_cash"],
                player["hidden_cash"],
                player["heat"],
                player["expose_meter"],
                match_id,
                round_no,
                player["user_id"],
            ),
        )

    for team_no, balance in game.vault.items():
        cursor.execute(
            "UPDATE TEAM SET vault_cash = %s WHERE match_id = %s AND team_no = %s",
            (balance, match_id, team_no),
        )

    phase = "VILLAGE_LOADING"
    if game.start:
        phase = "VILLAGE_GRANT"
    if game.grant:
        phase = "VILLAGE_PLAY"

    if phase != game.cycle["phase"]:
        cursor.execute(
            "UPDATE ROUND SET phase = %s WHERE match_id = %s AND round_no = %s",
            (phase, match_id, round_no),
        )
        game.cycle["phase"] = phase


# Save final #1-#5 rankings into JOINS and mark the match FINISHED in GAME_MATCH
def finish(cursor, game):
    game.rank()
    cycle = game.cycle
    match_id = cycle["match_id"]

    ordered = sorted(game.seats.values(), key=rank_sort_key)
    winner = ordered[0]
    outcome = ("WINNER: " + str(winner["display_name"]) + " (" + str(winner["role"]) + ")")[:80]

    for seat in game.seats.values():
        cursor.execute(
            """
            UPDATE JOINS
            SET final_score = %s, final_rank = %s
            WHERE match_id = %s AND user_id = %s
            """,
            (seat["final_score"], seat["final_rank"], match_id, seat["user_id"]),
        )

    cursor.execute(
        "UPDATE ROUND SET phase = 'VILLAGE_DONE', outcome = %s WHERE match_id = %s AND round_no = %s",
        (outcome, match_id, cycle["round_no"]),
    )
    cursor.execute("UPDATE GAME_MATCH SET status = 'FINISHED' WHERE match_id = %s", (match_id,))

    cycle["status"] = "FINISHED"
    cycle["outcome"] = outcome
    cycle["phase"] = "VILLAGE_DONE"


# Main handler called directly by match gameplay routes when a match is a live 3D village match
def serve_village(match_id, route_name):
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cycle = read_cycle(cursor, match_id)
        if cycle is None:
            return None

        seats = read_players(cursor, cycle)
        if len(seats) != 5 or cycle["status"] == "ABORTED":
            return jsonify({"ok": False, "message": "The village room has closed."}), 409

        history = read_events(cursor, match_id)
        game = VillageRound(cycle, seats, history, time.time())
        error_message = ""

        if cycle["status"] == "IN_PROGRESS":
            game.advance()
            if route_name != "state" and not game.finished():
                try:
                    payload = request.get_json(silent=True)
                    if payload is None:
                        payload = {}
                    game.take_input(route_name, payload)
                    game.advance()
                except Refused as reason:
                    error_message = str(reason)
                except (TypeError, ValueError, OverflowError, AttributeError):
                    connection.rollback()
                    return jsonify({"ok": False, "message": "Invalid move."}), 400

            if len(game.pending) > 0:
                write_actions(cursor, game)
            if game.finished():
                finish(cursor, game)
        elif route_name != "state":
            error_message = "Match finished."

        connection.commit()

        result = game.snapshot()
        result["ok"] = (error_message == "")
        result["message"] = error_message
        status_code = 409 if error_message != "" else 200
        return jsonify(result), status_code

    except Exception as err:
        if connection is not None:
            connection.rollback()
        print("Village match error:", err)
        return jsonify({"ok": False, "message": "Could not save this move."}), 500
    finally:
        close_database_resources(cursor, connection)
