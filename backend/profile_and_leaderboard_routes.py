# =============================================================================
# File: backend/profile_and_leaderboard_routes.py
# Purpose: Player Profile, Career Match History, Display Name Update,
#          Match Participants Recap, and Village Leaderboard APIs for Godot.
# Tables Used: USER, PLAYER, JOINS, GAME_MATCH, PLAYS, ROLE, TEAM
# =============================================================================

from flask import Blueprint, jsonify, request

from database_connection import (
    open_database_connection,
    open_dictionary_cursor,
    close_database_resources,
)

profile_and_leaderboard_blueprint = Blueprint("profile_and_leaderboard", __name__)


# Simple helper: format a MySQL timestamp as "YYYY-MM-DD HH:MM"
def format_time(dt_value):
    if dt_value is None:
        return ""
    return str(dt_value)[:16]


# Simple helper: compute win rate percentage safely (avoid division by zero)
def get_win_rate(wins, finished_matches):
    if finished_matches <= 0:
        return 0.0
    return round((wins * 100.0) / finished_matches, 1)


# Simple helper: build one player's profile, stats, and match history using plain SQL
def fetch_player_profile_bundle(cursor, target_user_id):
    # Query 1: Get basic account and display name
    cursor.execute(
        """
        SELECT
            USER.user_id,
            USER.username,
            USER.email,
            USER.is_email_verified,
            USER.created_at,
            PLAYER.display_name
        FROM USER
        INNER JOIN PLAYER
            ON USER.user_id = PLAYER.user_id
        WHERE USER.user_id = %s
        """,
        (target_user_id,),
    )
    user_row = cursor.fetchone()
    if user_row is None:
        return None

    # Query 2: Get this player's most-played role
    cursor.execute(
        """
        SELECT
            ROLE.role_name,
            COUNT(DISTINCT PLAYS.match_id) AS matches_with_role
        FROM PLAYS
        INNER JOIN ROLE
            ON PLAYS.role_id = ROLE.role_id
        WHERE PLAYS.user_id = %s
        GROUP BY ROLE.role_id, ROLE.role_name
        ORDER BY matches_with_role DESC, ROLE.role_id ASC
        LIMIT 1
        """,
        (target_user_id,),
    )
    fav_row = cursor.fetchone()
    favorite_role_name = fav_row["role_name"] if fav_row is not None else "No Role Yet"
    favorite_role_matches = int(fav_row["matches_with_role"]) if fav_row is not None else 0

    # Query 3: Get all matches this player joined (newest first)
    cursor.execute(
        """
        SELECT
            GAME_MATCH.match_id,
            GAME_MATCH.join_code,
            GAME_MATCH.mode,
            GAME_MATCH.status,
            GAME_MATCH.started_at,
            JOINS.team_no,
            JOINS.final_score,
            JOINS.final_rank,
            JOINS.joined_at,
            TEAM.team_name,
            TEAM.vault_cash
        FROM JOINS
        INNER JOIN GAME_MATCH
            ON JOINS.match_id = GAME_MATCH.match_id
        LEFT JOIN TEAM
            ON JOINS.match_id = TEAM.match_id
           AND JOINS.team_no = TEAM.team_no
        WHERE JOINS.user_id = %s
        ORDER BY GAME_MATCH.started_at DESC, GAME_MATCH.match_id DESC
        LIMIT 50
        """,
        (target_user_id,),
    )
    joined_rows = cursor.fetchall()

    # Count stats cleanly in a simple Python loop (easy to read and explain!)
    total_matches = len(joined_rows)
    finished_matches = 0
    total_wins = 0
    top3_finishes = 0
    career_total_score = 0
    best_score = 0
    best_rank = 0
    match_history = []

    for row in joined_rows:
        match_id = int(row["match_id"])
        status = str(row["status"])
        score = int(row["final_score"] or 0)
        rank = int(row["final_rank"] or 0)
        team_no = int(row["team_no"])

        if status == "FINISHED":
            finished_matches = finished_matches + 1
            career_total_score = career_total_score + score
            if score > best_score:
                best_score = score
            if rank == 1:
                total_wins = total_wins + 1
            if rank >= 1 and rank <= 3:
                top3_finishes = top3_finishes + 1
            if rank > 0 and (best_rank == 0 or rank < best_rank):
                best_rank = rank

        # Count how many players were in this match
        cursor.execute("SELECT COUNT(*) AS cnt FROM JOINS WHERE match_id = %s", (match_id,))
        total_players = int(cursor.fetchone()["cnt"] or 1)

        # Look up the player's role and peak numbers in this match
        cursor.execute(
            """
            SELECT
                ROLE.role_name,
                ROLE.type AS role_side,
                COUNT(DISTINCT PLAYS.round_no) AS cycles_played,
                MAX(PLAYS.pocket_cash + PLAYS.hidden_cash) AS total_haul,
                MAX(PLAYS.heat) AS peak_heat
            FROM PLAYS
            INNER JOIN ROLE
                ON PLAYS.role_id = ROLE.role_id
            WHERE PLAYS.user_id = %s
              AND PLAYS.match_id = %s
            GROUP BY ROLE.role_name, ROLE.type
            LIMIT 1
            """,
            (target_user_id, match_id),
        )
        play_info = cursor.fetchone()
        if play_info is not None:
            role_name = str(play_info["role_name"])
            role_side = str(play_info["role_side"])
            cycles_played = int(play_info["cycles_played"] or 0)
            total_haul = int(play_info["total_haul"] or 0)
            peak_heat = round(float(play_info["peak_heat"] or 0.0), 1)
        else:
            role_name = "Unassigned"
            role_side = "Pending"
            cycles_played = 0
            total_haul = 0
            peak_heat = 0.0

        team_name = row["team_name"]
        if not team_name:
            team_name = "Corruption Syndicate" if team_no == 1 else "Village Authorities"

        match_history.append({
            "match_id": match_id,
            "join_code": str(row["join_code"]),
            "mode": str(row["mode"]),
            "status": status,
            "started_at": format_time(row["started_at"]),
            "joined_at": format_time(row["joined_at"]),
            "team_no": team_no,
            "team_name": str(team_name),
            "team_vault_cash": int(row["vault_cash"] or 0),
            "role_name": role_name,
            "role_side": role_side,
            "final_score": score,
            "final_rank": rank,
            "total_players": total_players,
            "cycles_played": cycles_played,
            "total_haul": total_haul,
            "peak_heat": peak_heat,
        })

    average_score = 0
    if finished_matches > 0:
        average_score = int(round(career_total_score / finished_matches))

    return {
        "profile": {
            "user_id": int(user_row["user_id"]),
            "username": str(user_row["username"]),
            "display_name": str(user_row["display_name"]),
            "email": str(user_row["email"]),
            "is_email_verified": bool(user_row["is_email_verified"]),
            "created_at": format_time(user_row["created_at"]),
        },
        "stats": {
            "total_matches": total_matches,
            "finished_matches": finished_matches,
            "total_wins": total_wins,
            "top3_finishes": top3_finishes,
            "win_rate_pct": get_win_rate(total_wins, finished_matches),
            "career_total_score": career_total_score,
            "best_score": best_score,
            "average_score": average_score,
            "best_rank": best_rank,
            "favorite_role": favorite_role_name,
            "favorite_role_matches": favorite_role_matches,
        },
        "match_history": match_history,
    }


# Helper used by sorting (plain function instead of lambda!)
def player_sort_key(item):
    return (-item["total_wins"], -item["average_score"], -item["best_score"], item["user_id"])


# -----------------------------------------------------------------------------
# ROUTE 1: List all registered players
# -----------------------------------------------------------------------------
@profile_and_leaderboard_blueprint.route("/api/players", methods=["GET"])
def list_all_village_players():
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT USER.user_id, USER.username, PLAYER.display_name
            FROM USER
            INNER JOIN PLAYER ON USER.user_id = PLAYER.user_id
            ORDER BY USER.user_id ASC
            """
        )
        all_players = cursor.fetchall()

        result = []
        for p in all_players:
            uid = int(p["user_id"])
            bundle = fetch_player_profile_bundle(cursor, uid)
            st = bundle["stats"]
            result.append({
                "user_id": uid,
                "username": str(p["username"]),
                "display_name": str(p["display_name"]),
                "total_matches": st["total_matches"],
                "finished_matches": st["finished_matches"],
                "total_wins": st["total_wins"],
                "best_score": st["best_score"],
                "average_score": st["average_score"],
            })

        result.sort(key=player_sort_key)
        return jsonify({"ok": True, "players": result}), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Could not load players list.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


# -----------------------------------------------------------------------------
# ROUTE 2: Get one player's full profile, stats, and match history
# -----------------------------------------------------------------------------
@profile_and_leaderboard_blueprint.route("/api/players/<int:user_id>/profile", methods=["GET"])
def get_player_profile_dossier(user_id):
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        bundle = fetch_player_profile_bundle(cursor, user_id)
        if bundle is None:
            return jsonify({"ok": False, "message": "Player profile not found."}), 404

        return jsonify({
            "ok": True,
            "profile": bundle["profile"],
            "stats": bundle["stats"],
            "match_history": bundle["match_history"],
        }), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Could not load player profile.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


# -----------------------------------------------------------------------------
# ROUTE 3: Update a player's display name in PLAYER table
# -----------------------------------------------------------------------------
@profile_and_leaderboard_blueprint.route("/api/players/<int:user_id>/profile", methods=["PUT", "POST"])
def update_player_profile_display_name(user_id):
    data = request.get_json(silent=True)
    if data is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    new_name = str(data.get("display_name", "")).strip()
    if len(new_name) < 2 or len(new_name) > 40:
        return jsonify({"ok": False, "message": "Display name must be between 2 and 40 characters."}), 400

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("SELECT user_id FROM PLAYER WHERE user_id = %s", (user_id,))
        if cursor.fetchone() is None:
            return jsonify({"ok": False, "message": "Player profile not found."}), 404

        cursor.execute("UPDATE PLAYER SET display_name = %s WHERE user_id = %s", (new_name, user_id))
        connection.commit()

        refreshed = fetch_player_profile_bundle(cursor, user_id)
        return jsonify({
            "ok": True,
            "message": "Display name updated successfully.",
            "profile": refreshed["profile"],
            "stats": refreshed["stats"],
            "match_history": refreshed["match_history"],
        }), 200

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({"ok": False, "message": "Could not update player profile.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


# -----------------------------------------------------------------------------
# ROUTE 4: All-Time Village Leaderboard
# -----------------------------------------------------------------------------
@profile_and_leaderboard_blueprint.route("/api/leaderboard", methods=["GET"])
def get_all_time_village_leaderboard():
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT USER.user_id, USER.username, PLAYER.display_name
            FROM USER
            INNER JOIN PLAYER ON USER.user_id = PLAYER.user_id
            ORDER BY USER.user_id ASC
            LIMIT 50
            """
        )
        all_players = cursor.fetchall()

        entries = []
        for p in all_players:
            uid = int(p["user_id"])
            bundle = fetch_player_profile_bundle(cursor, uid)
            st = bundle["stats"]
            entries.append({
                "user_id": uid,
                "username": str(p["username"]),
                "display_name": str(p["display_name"]),
                "matches_played": st["total_matches"],
                "finished_matches": st["finished_matches"],
                "total_wins": st["total_wins"],
                "win_rate_pct": st["win_rate_pct"],
                "average_score": st["average_score"],
                "best_score": st["best_score"],
            })

        entries.sort(key=player_sort_key)
        for index in range(len(entries)):
            entries[index]["standing"] = index + 1

        return jsonify({"ok": True, "leaderboard": entries}), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Could not load leaderboard.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)


# -----------------------------------------------------------------------------
# ROUTE 5: Match Participants Recap (all players in one match)
# -----------------------------------------------------------------------------
@profile_and_leaderboard_blueprint.route("/api/matches/<int:match_id>/participants", methods=["GET"])
def get_match_participants_recap(match_id):
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            "SELECT match_id, join_code, mode, status, started_at FROM GAME_MATCH WHERE match_id = %s",
            (match_id,),
        )
        match_row = cursor.fetchone()
        if match_row is None:
            return jsonify({"ok": False, "message": "Match not found."}), 404

        cursor.execute(
            """
            SELECT
                JOINS.user_id,
                USER.username,
                PLAYER.display_name,
                JOINS.team_no,
                JOINS.final_score,
                JOINS.final_rank,
                TEAM.team_name
            FROM JOINS
            INNER JOIN PLAYER ON JOINS.user_id = PLAYER.user_id
            INNER JOIN USER ON PLAYER.user_id = USER.user_id
            LEFT JOIN TEAM
                ON JOINS.match_id = TEAM.match_id
               AND JOINS.team_no = TEAM.team_no
            WHERE JOINS.match_id = %s
            ORDER BY JOINS.final_rank ASC, JOINS.final_score DESC
            """,
            (match_id,),
        )
        rows = cursor.fetchall()

        match_status = str(match_row["status"])
        participants = []
        for row in rows:
            uid = int(row["user_id"])
            team_no = int(row["team_no"])
            rank = int(row["final_rank"] or 0)

            cursor.execute(
                """
                SELECT ROLE.role_name, ROLE.type AS role_side
                FROM PLAYS
                INNER JOIN ROLE ON PLAYS.role_id = ROLE.role_id
                WHERE PLAYS.user_id = %s AND PLAYS.match_id = %s
                LIMIT 1
                """,
                (uid, match_id),
            )
            role_row = cursor.fetchone()
            role_name = str(role_row["role_name"]) if role_row is not None else "Unassigned"
            role_side = str(role_row["role_side"]) if role_row is not None else "Pending"

            team_name = row["team_name"]
            if not team_name:
                team_name = "Corruption Syndicate" if team_no == 1 else "Village Authorities"

            participants.append({
                "user_id": uid,
                "username": str(row["username"]),
                "display_name": str(row["display_name"]),
                "team_no": team_no,
                "team_name": str(team_name),
                "role_name": role_name,
                "role_side": role_side,
                "final_rank": rank,
                "final_score": int(row["final_score"] or 0),
                "is_winner": (match_status == "FINISHED" and rank == 1),
            })

        return jsonify({
            "ok": True,
            "match": {
                "match_id": int(match_row["match_id"]),
                "join_code": str(match_row["join_code"]),
                "mode": str(match_row["mode"]),
                "status": match_status,
                "started_at": format_time(match_row["started_at"]),
                "total_players": len(participants),
            },
            "participants": participants,
        }), 200

    except Exception as err:
        return jsonify({"ok": False, "message": "Could not load match players.", "detail": str(err)}), 500
    finally:
        close_database_resources(cursor, connection)
