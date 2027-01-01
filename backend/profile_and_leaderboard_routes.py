# File: backend/profile_and_leaderboard_routes.py
# Purpose: Official CSE370 Feature #3 (Player Profile Management & Career Match Dossier)
#          plus Feature #12 Companion All-Time Leaderboard JSON API for Godot Client.
# Tables Used: USER, PLAYER, JOINS, GAME_MATCH, PLAYS, ROLE, TEAM
# Rule: Raw parameterized MySQL 8 SQL via mysql-connector-python ONLY (strictly NO ORM!).
# Handover Note for Abrar:
#   - Auto-registered by backend/app.py via optional_blueprints (zero merge conflicts).
#   - Standalone Web Admin/Profile UI will be built separately by Abrar later; this module
#     exposes pure JSON REST APIs consumed directly by Godot's PlayerProfile.tscn.
#   - When Feature #1 (authentication_routes.py) merges, attach session/token ownership check
#     inside update_player_profile_display_name() (PUT /api/players/<user_id>/profile).
#   - When Feature #12 (match-finish scoring) merges, add POST /api/matches/<match_id>/finish
#     inside this same Blueprint to write JOINS.final_score, JOINS.final_rank & status='FINISHED'.

from flask import Blueprint, jsonify, request
from database_connection import (
    open_database_connection,
    open_dictionary_cursor,
    close_database_resources,
)

profile_and_leaderboard_blueprint = Blueprint("profile_and_leaderboard", __name__)


def format_timestamp_readable(timestamp_value):
    if timestamp_value is None:
        return ""
    if hasattr(timestamp_value, "strftime"):
        return timestamp_value.strftime("%Y-%m-%d %H:%M")
    return str(timestamp_value)


def calculate_win_rate_percentage(total_wins_count, finished_matches_count):
    if finished_matches_count <= 0:
        return 0.0
    return round((float(total_wins_count) * 100.0) / float(finished_matches_count), 1)


def fetch_player_profile_bundle(database_cursor, target_user_id):
    """Run raw SQL joins and aggregations to build complete Player Profile and Career Match History."""
    # Query 1: Core account + career aggregate stats (finished-match guarded so unfinished lobbies never skew stats)
    profile_stats_sql = (
        "SELECT "
        "    user_account.user_id, "
        "    user_account.username, "
        "    user_account.email, "
        "    user_account.is_email_verified, "
        "    user_account.created_at, "
        "    player_profile.display_name, "
        "    COUNT(DISTINCT join_record.match_id) AS total_matches, "
        "    COALESCE(SUM(CASE WHEN match_record.status = 'FINISHED' THEN 1 ELSE 0 END), 0) AS finished_matches, "
        "    COALESCE(SUM(CASE WHEN match_record.status = 'FINISHED' AND join_record.final_rank = 1 THEN 1 ELSE 0 END), 0) AS total_wins, "
        "    COALESCE(SUM(CASE WHEN match_record.status = 'FINISHED' AND join_record.final_rank BETWEEN 1 AND 3 THEN 1 ELSE 0 END), 0) AS top3_finishes, "
        "    COALESCE(SUM(CASE WHEN match_record.status = 'FINISHED' THEN join_record.final_score ELSE 0 END), 0) AS career_total_score, "
        "    COALESCE(MAX(CASE WHEN match_record.status = 'FINISHED' THEN join_record.final_score ELSE 0 END), 0) AS best_score, "
        "    COALESCE(ROUND(AVG(CASE WHEN match_record.status = 'FINISHED' THEN join_record.final_score END)), 0) AS average_score, "
        "    MIN(CASE WHEN match_record.status = 'FINISHED' AND join_record.final_rank > 0 THEN join_record.final_rank END) AS best_rank "
        "FROM USER AS user_account "
        "INNER JOIN PLAYER AS player_profile "
        "    ON user_account.user_id = player_profile.user_id "
        "LEFT JOIN JOINS AS join_record "
        "    ON player_profile.user_id = join_record.user_id "
        "LEFT JOIN GAME_MATCH AS match_record "
        "    ON join_record.match_id = match_record.match_id "
        "WHERE user_account.user_id = %s "
        "GROUP BY "
        "    user_account.user_id, user_account.username, user_account.email, "
        "    user_account.is_email_verified, user_account.created_at, player_profile.display_name"
    )
    database_cursor.execute(profile_stats_sql, (target_user_id,))
    summary_row = database_cursor.fetchone()
    if summary_row is None:
        return None

    # Query 2: Most-played role aggregation (PLAYS INNER JOIN ROLE + GROUP BY role_id)
    favorite_role_sql = (
        "SELECT "
        "    role_catalog.role_id, "
        "    role_catalog.role_name, "
        "    role_catalog.type AS role_side, "
        "    COUNT(DISTINCT play_record.match_id) AS matches_with_role "
        "FROM PLAYS AS play_record "
        "INNER JOIN ROLE AS role_catalog "
        "    ON play_record.role_id = role_catalog.role_id "
        "WHERE play_record.user_id = %s "
        "GROUP BY role_catalog.role_id, role_catalog.role_name, role_catalog.type "
        "ORDER BY matches_with_role DESC, role_catalog.role_id ASC "
        "LIMIT 1"
    )
    database_cursor.execute(favorite_role_sql, (target_user_id,))
    favorite_role_row = database_cursor.fetchone()

    # Query 3: Career Match History (5-table JOIN: PLAYER -> JOINS -> GAME_MATCH -> PLAYS summary -> ROLE + LEFT JOIN TEAM)
    # Uses grouped derived LEFT JOINs for both PLAYS (prevents 3-cycle row duplication) and seat counts (zero correlated SELECT subqueries).
    match_history_sql = (
        "SELECT "
        "    match_record.match_id, "
        "    match_record.join_code, "
        "    match_record.mode, "
        "    match_record.status, "
        "    match_record.started_at, "
        "    join_record.team_no, "
        "    join_record.final_score, "
        "    join_record.final_rank, "
        "    join_record.joined_at, "
        "    COALESCE(team_record.team_name, CASE WHEN join_record.team_no = 1 THEN 'Corruption Syndicate' ELSE 'Village Authorities' END) AS team_name, "
        "    COALESCE(team_record.vault_cash, 0) AS team_vault_cash, "
        "    COALESCE(role_catalog.role_name, 'Unassigned') AS role_name, "
        "    COALESCE(role_catalog.type, 'Pending') AS role_side, "
        "    COALESCE(play_summary.cycles_played, 0) AS cycles_played, "
        "    COALESCE(play_summary.total_haul, 0) AS total_haul, "
        "    COALESCE(play_summary.peak_heat, 0.0) AS peak_heat, "
        "    COALESCE(match_seat_counts.total_players, 1) AS total_players "
        "FROM PLAYER AS player_profile "
        "INNER JOIN JOINS AS join_record "
        "    ON player_profile.user_id = join_record.user_id "
        "INNER JOIN GAME_MATCH AS match_record "
        "    ON join_record.match_id = match_record.match_id "
        "LEFT JOIN TEAM AS team_record "
        "    ON join_record.match_id = team_record.match_id "
        "    AND join_record.team_no = team_record.team_no "
        "LEFT JOIN ( "
        "    SELECT "
        "        match_id, "
        "        COUNT(*) AS total_players "
        "    FROM JOINS "
        "    GROUP BY match_id "
        ") AS match_seat_counts "
        "    ON match_seat_counts.match_id = match_record.match_id "
        "LEFT JOIN ( "
        "    SELECT "
        "        user_id, "
        "        match_id, "
        "        MAX(role_id) AS role_id, "
        "        COUNT(DISTINCT round_no) AS cycles_played, "
        "        MAX(pocket_cash + hidden_cash) AS total_haul, "
        "        MAX(heat) AS peak_heat "
        "    FROM PLAYS "
        "    WHERE user_id = %s "
        "    GROUP BY user_id, match_id "
        ") AS play_summary "
        "    ON play_summary.user_id = join_record.user_id "
        "    AND play_summary.match_id = join_record.match_id "
        "LEFT JOIN ROLE AS role_catalog "
        "    ON play_summary.role_id = role_catalog.role_id "
        "WHERE player_profile.user_id = %s "
        "ORDER BY match_record.started_at DESC, match_record.match_id DESC "
        "LIMIT 50"
    )
    database_cursor.execute(match_history_sql, (target_user_id, target_user_id))
    history_rows = database_cursor.fetchall()

    total_matches = int(summary_row["total_matches"] or 0)
    finished_matches = int(summary_row["finished_matches"] or 0)
    total_wins = int(summary_row["total_wins"] or 0)
    win_rate_percentage = calculate_win_rate_percentage(total_wins, finished_matches)

    best_rank_value = 0
    if summary_row["best_rank"] is not None:
        best_rank_value = int(summary_row["best_rank"])

    favorite_role_name = "No Role Yet"
    favorite_role_matches = 0
    if favorite_role_row is not None:
        favorite_role_name = str(favorite_role_row["role_name"])
        favorite_role_matches = int(favorite_role_row["matches_with_role"] or 0)

    formatted_history = []
    for i in range(len(history_rows)):
        history_row = history_rows[i]
        formatted_history.append({
            "match_id": int(history_row["match_id"]),
            "join_code": str(history_row["join_code"]),
            "mode": str(history_row["mode"]),
            "status": str(history_row["status"]),
            "started_at": format_timestamp_readable(history_row["started_at"]),
            "joined_at": format_timestamp_readable(history_row["joined_at"]),
            "team_no": int(history_row["team_no"]),
            "team_name": str(history_row["team_name"]),
            "team_vault_cash": int(history_row["team_vault_cash"] or 0),
            "role_name": str(history_row["role_name"]),
            "role_side": str(history_row["role_side"]),
            "final_score": int(history_row["final_score"] or 0),
            "final_rank": int(history_row["final_rank"] or 0),
            "total_players": int(history_row["total_players"] or 1),
            "cycles_played": int(history_row["cycles_played"] or 0),
            "total_haul": int(history_row["total_haul"] or 0),
            "peak_heat": round(float(history_row["peak_heat"] or 0.0), 1),
        })

    return {
        "profile": {
            "user_id": int(summary_row["user_id"]),
            "username": str(summary_row["username"]),
            "display_name": str(summary_row["display_name"]),
            "email": str(summary_row["email"]),
            "is_email_verified": bool(summary_row["is_email_verified"]),
            "created_at": format_timestamp_readable(summary_row["created_at"]),
        },
        "stats": {
            "total_matches": total_matches,
            "finished_matches": finished_matches,
            "total_wins": total_wins,
            "top3_finishes": int(summary_row["top3_finishes"] or 0),
            "win_rate_pct": win_rate_percentage,
            "career_total_score": int(summary_row["career_total_score"] or 0),
            "best_score": int(summary_row["best_score"] or 0),
            "average_score": int(summary_row["average_score"] or 0),
            "best_rank": best_rank_value,
            "favorite_role": favorite_role_name,
            "favorite_role_matches": favorite_role_matches,
        },
        "match_history": formatted_history,
    }


# -----------------------------------------------------------------------------
# API ROUTE 1 (Feature #3): List all registered players
# -----------------------------------------------------------------------------
@profile_and_leaderboard_blueprint.route("/api/players", methods=["GET"])
def list_all_village_players():
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        players_sql = (
            "SELECT "
            "    user_account.user_id, "
            "    user_account.username, "
            "    player_profile.display_name, "
            "    COUNT(DISTINCT join_record.match_id) AS total_matches, "
            "    COALESCE(SUM(CASE WHEN match_record.status = 'FINISHED' THEN 1 ELSE 0 END), 0) AS finished_matches, "
            "    COALESCE(SUM(CASE WHEN match_record.status = 'FINISHED' AND join_record.final_rank = 1 THEN 1 ELSE 0 END), 0) AS total_wins, "
            "    COALESCE(MAX(CASE WHEN match_record.status = 'FINISHED' THEN join_record.final_score ELSE 0 END), 0) AS best_score "
            "FROM USER AS user_account "
            "INNER JOIN PLAYER AS player_profile "
            "    ON user_account.user_id = player_profile.user_id "
            "LEFT JOIN JOINS AS join_record "
            "    ON player_profile.user_id = join_record.user_id "
            "LEFT JOIN GAME_MATCH AS match_record "
            "    ON join_record.match_id = match_record.match_id "
            "GROUP BY user_account.user_id, user_account.username, player_profile.display_name "
            "ORDER BY total_wins DESC, best_score DESC, total_matches DESC, user_account.user_id ASC"
        )
        database_cursor.execute(players_sql)
        player_rows = database_cursor.fetchall()

        player_list = []
        for i in range(len(player_rows)):
            player_row = player_rows[i]
            player_list.append({
                "user_id": int(player_row["user_id"]),
                "username": str(player_row["username"]),
                "display_name": str(player_row["display_name"]),
                "total_matches": int(player_row["total_matches"] or 0),
                "finished_matches": int(player_row["finished_matches"] or 0),
                "total_wins": int(player_row["total_wins"] or 0),
                "best_score": int(player_row["best_score"] or 0),
            })
        return jsonify({"ok": True, "players": player_list}), 200
    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not load players list.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# -----------------------------------------------------------------------------
# API ROUTE 2 (Feature #3): Get full Player Profile, Career Stats & Match History
# -----------------------------------------------------------------------------
@profile_and_leaderboard_blueprint.route("/api/players/<int:user_id>/profile", methods=["GET"])
def get_player_profile_dossier(user_id):
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        profile_bundle = fetch_player_profile_bundle(database_cursor, user_id)
        if profile_bundle is None:
            return jsonify({"ok": False, "message": "Player profile not found."}), 404

        return jsonify({
            "ok": True,
            "profile": profile_bundle["profile"],
            "stats": profile_bundle["stats"],
            "match_history": profile_bundle["match_history"],
        }), 200
    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not load player profile right now.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# -----------------------------------------------------------------------------
# API ROUTE 3 (Feature #3): Update Player Display Name atomically
# Handover Note (Abrar): Attach Feature #1 authenticated session/token check here.
# -----------------------------------------------------------------------------
@profile_and_leaderboard_blueprint.route("/api/players/<int:user_id>/profile", methods=["PUT", "POST"])
def update_player_profile_display_name(user_id):
    request_payload = request.get_json(silent=True)
    if request_payload is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    new_display_name = str(request_payload.get("display_name", "")).strip()
    if len(new_display_name) < 2 or len(new_display_name) > 40:
        return jsonify({
            "ok": False,
            "message": "Display name must be between 2 and 40 characters.",
        }), 400

    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        lock_player_sql = "SELECT user_id FROM PLAYER WHERE user_id = %s FOR UPDATE"
        database_cursor.execute(lock_player_sql, (user_id,))
        existing_player_row = database_cursor.fetchone()
        if existing_player_row is None:
            return jsonify({"ok": False, "message": "Player profile not found."}), 404

        update_player_sql = "UPDATE PLAYER SET display_name = %s WHERE user_id = %s"
        database_cursor.execute(update_player_sql, (new_display_name, user_id))
        database_connection.commit()

        refreshed_bundle = fetch_player_profile_bundle(database_cursor, user_id)
        return jsonify({
            "ok": True,
            "message": "Display name updated successfully.",
            "profile": refreshed_bundle["profile"],
            "stats": refreshed_bundle["stats"],
            "match_history": refreshed_bundle["match_history"],
        }), 200
    except Exception as error_object:
        if database_connection is not None:
            database_connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not update player profile right now.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# -----------------------------------------------------------------------------
# API ROUTE 4 (Feature #12 Companion): All-Time Village Leaderboard (4-Table JOIN)
# Uses identical finished_matches denominator as Profile KPI so Win Rate never contradicts!
# -----------------------------------------------------------------------------
@profile_and_leaderboard_blueprint.route("/api/leaderboard", methods=["GET"])
def get_all_time_village_leaderboard():
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        leaderboard_sql = (
            "SELECT "
            "    player_profile.user_id, "
            "    user_account.username, "
            "    player_profile.display_name, "
            "    COUNT(DISTINCT join_record.match_id) AS matches_played, "
            "    COALESCE(SUM(CASE WHEN match_record.status = 'FINISHED' THEN 1 ELSE 0 END), 0) AS finished_matches, "
            "    COALESCE(SUM(CASE WHEN match_record.status = 'FINISHED' AND join_record.final_rank = 1 THEN 1 ELSE 0 END), 0) AS total_wins, "
            "    COALESCE(ROUND(AVG(CASE WHEN match_record.status = 'FINISHED' THEN join_record.final_score END)), 0) AS average_score, "
            "    COALESCE(MAX(CASE WHEN match_record.status = 'FINISHED' THEN join_record.final_score ELSE 0 END), 0) AS best_score "
            "FROM USER AS user_account "
            "INNER JOIN PLAYER AS player_profile "
            "    ON user_account.user_id = player_profile.user_id "
            "LEFT JOIN JOINS AS join_record "
            "    ON player_profile.user_id = join_record.user_id "
            "LEFT JOIN GAME_MATCH AS match_record "
            "    ON join_record.match_id = match_record.match_id "
            "GROUP BY player_profile.user_id, user_account.username, player_profile.display_name "
            "ORDER BY total_wins DESC, average_score DESC, best_score DESC, finished_matches DESC, user_account.user_id ASC "
            "LIMIT 50"
        )
        database_cursor.execute(leaderboard_sql)
        leaderboard_rows = database_cursor.fetchall()

        leaderboard_entries = []
        for i in range(len(leaderboard_rows)):
            leaderboard_row = leaderboard_rows[i]
            standing_number = i + 1
            matches_played_count = int(leaderboard_row["matches_played"] or 0)
            finished_matches_count = int(leaderboard_row["finished_matches"] or 0)
            total_wins_count = int(leaderboard_row["total_wins"] or 0)
            leaderboard_entries.append({
                "standing": standing_number,
                "user_id": int(leaderboard_row["user_id"]),
                "username": str(leaderboard_row["username"]),
                "display_name": str(leaderboard_row["display_name"]),
                "matches_played": matches_played_count,
                "finished_matches": finished_matches_count,
                "total_wins": total_wins_count,
                "win_rate_pct": calculate_win_rate_percentage(total_wins_count, finished_matches_count),
                "average_score": int(leaderboard_row["average_score"] or 0),
                "best_score": int(leaderboard_row["best_score"] or 0),
            })

        return jsonify({"ok": True, "leaderboard": leaderboard_entries}), 200
    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not load leaderboard right now.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)


# -----------------------------------------------------------------------------
# API ROUTE 5 (Feature #3): Match Participants & Scoreboard Breakdown (5-Table JOIN)
# Triggered when a player clicks any match card in PlayerProfile.tscn to see
# everyone they played with, each player's rank, role, and final score.
# -----------------------------------------------------------------------------
@profile_and_leaderboard_blueprint.route("/api/matches/<int:match_id>/participants", methods=["GET"])
def get_match_participants_recap(match_id):
    database_connection = None
    database_cursor = None
    try:
        database_connection = open_database_connection()
        database_cursor = open_dictionary_cursor(database_connection)

        match_lookup_sql = (
            "SELECT match_id, join_code, mode, status, started_at "
            "FROM GAME_MATCH "
            "WHERE match_id = %s"
        )
        database_cursor.execute(match_lookup_sql, (match_id,))
        match_row = database_cursor.fetchone()
        if match_row is None:
            return jsonify({"ok": False, "message": "Match not found."}), 404

        participants_sql = (
            "SELECT "
            "    join_record.user_id, "
            "    user_account.username, "
            "    player_profile.display_name, "
            "    join_record.team_no, "
            "    join_record.final_score, "
            "    join_record.final_rank, "
            "    COALESCE(team_record.team_name, CASE WHEN join_record.team_no = 1 THEN 'Corruption Syndicate' ELSE 'Village Authorities' END) AS team_name, "
            "    COALESCE(role_catalog.role_name, 'Unassigned') AS role_name, "
            "    COALESCE(role_catalog.type, 'Pending') AS role_side "
            "FROM JOINS AS join_record "
            "INNER JOIN PLAYER AS player_profile "
            "    ON join_record.user_id = player_profile.user_id "
            "INNER JOIN USER AS user_account "
            "    ON player_profile.user_id = user_account.user_id "
            "LEFT JOIN TEAM AS team_record "
            "    ON join_record.match_id = team_record.match_id "
            "    AND join_record.team_no = team_record.team_no "
            "LEFT JOIN ( "
            "    SELECT "
            "        user_id, "
            "        match_id, "
            "        MAX(role_id) AS role_id "
            "    FROM PLAYS "
            "    WHERE match_id = %s "
            "    GROUP BY user_id, match_id "
            ") AS play_summary "
            "    ON play_summary.user_id = join_record.user_id "
            "    AND play_summary.match_id = join_record.match_id "
            "LEFT JOIN ROLE AS role_catalog "
            "    ON play_summary.role_id = role_catalog.role_id "
            "WHERE join_record.match_id = %s "
            "ORDER BY "
            "    CASE WHEN join_record.final_rank > 0 THEN 0 ELSE 1 END ASC, "
            "    join_record.final_rank ASC, "
            "    join_record.final_score DESC, "
            "    join_record.joined_at ASC"
        )
        database_cursor.execute(participants_sql, (match_id, match_id))
        participant_rows = database_cursor.fetchall()

        match_status_text = str(match_row["status"])
        participants_list = []
        for i in range(len(participant_rows)):
            participant_row = participant_rows[i]
            final_rank_value = int(participant_row["final_rank"] or 0)
            is_match_winner = (match_status_text == "FINISHED" and final_rank_value == 1)
            participants_list.append({
                "user_id": int(participant_row["user_id"]),
                "username": str(participant_row["username"]),
                "display_name": str(participant_row["display_name"]),
                "team_no": int(participant_row["team_no"]),
                "team_name": str(participant_row["team_name"]),
                "role_name": str(participant_row["role_name"]),
                "role_side": str(participant_row["role_side"]),
                "final_rank": final_rank_value,
                "final_score": int(participant_row["final_score"] or 0),
                "is_winner": is_match_winner,
            })

        return jsonify({
            "ok": True,
            "match": {
                "match_id": int(match_row["match_id"]),
                "join_code": str(match_row["join_code"]),
                "mode": str(match_row["mode"]),
                "status": match_status_text,
                "started_at": format_timestamp_readable(match_row["started_at"]),
                "total_players": len(participants_list),
            },
            "participants": participants_list,
        }), 200
    except Exception as error_object:
        return jsonify({
            "ok": False,
            "message": "Could not load match players right now.",
            "detail": str(error_object),
        }), 500
    finally:
        close_database_resources(database_cursor, database_connection)
