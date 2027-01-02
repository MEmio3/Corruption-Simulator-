# =============================================================================
# File: backend/admin_console_routes.py
# Purpose: Beginner-Friendly Flask Admin Panel & Database Reports
#          for Corruption Simulator: Village Edition (CSE370 Project).
#
# Staff Authority Levels (uses existing ADMIN.admin_level column — zero schema edits!):
#   1. SUPER_ADMIN (Only 1 owner account; nobody can create a second Super Admin)
#        - Add or remove Admin & Moderator staff
#        - Ban / Unban players
#        - Edit or Delete player data and matches
#        - Edit Game Role descriptions
#   2. GAME_ADMIN (Displayed as "Admin")
#        - Ban / Unban players
#        - Edit or Delete player data and matches
#        - Cannot add or remove staff accounts
#   3. MODERATOR (Displayed as "Moderator")
#        - ONLY Ban / Unban players and view reports
#        - Cannot edit/delete players, cannot delete matches, cannot manage staff
#
# Why this code is easy to read and explain to faculty:
#   - Plain Python functions only (no async/await, no arrow/lambda functions).
#   - Simple, direct MySQL SQL queries (no ORM, no deeply nested subqueries).
#   - Standard HTML forms (GET and POST) with ZERO JavaScript required.
#
# Default Starter Super Admin Login:
#   URL      : http://127.0.0.1:5000/admin
#   Username : admin
#   Password : admin123
# =============================================================================

import hashlib
from flask import (
    Blueprint,
    flash,
    redirect,
    render_template,
    request,
    session,
    url_for,
)

from database_connection import (
    open_database_connection,
    open_dictionary_cursor,
    close_database_resources,
)

# Blueprint loaded automatically by backend/app.py
admin_console_blueprint = Blueprint("admin_console", __name__)


# =============================================================================
# SIMPLE HELPER FUNCTIONS
# =============================================================================

# Turn a plain password into a SHA-256 hash before saving or checking in MySQL.
def make_password_hash(plain_password):
    salted_password = "cs370_village_" + str(plain_password)
    return hashlib.sha256(salted_password.encode("utf-8")).hexdigest()


# Friendly display name for ADMIN.admin_level values
def format_admin_level_label(level_code):
    code = str(level_code or "").upper()
    if code == "SUPER_ADMIN":
        return "Super Admin"
    if code == "GAME_ADMIN":
        return "Admin"
    return "Moderator"


# Pick a character portrait from backend/static/admin/portraits/ (no DB column needed!)
def get_portrait_file(role_or_level, user_id):
    text = str(role_or_level or "").lower()

    if "politician" in text or "chairman" in text or "super_admin" in text:
        return "portrait_chairman.png"
    if "construction" in text or "builder" in text:
        return "portrait_builder.png"
    if "wholesaler" in text:
        return "portrait_wholesaler.png"
    if "police" in text or "game_admin" in text:
        return "portrait_police.png"
    if "reporter" in text or "news" in text or "moderator" in text:
        return "portrait_reporter.png"

    all_portraits = [
        "portrait_builder.png",
        "portrait_chairman.png",
        "portrait_wholesaler.png",
        "portrait_police.png",
        "portrait_reporter.png",
    ]
    return all_portraits[int(user_id or 0) % len(all_portraits)]


# Format MySQL timestamps cleanly as "YYYY-MM-DD HH:MM"
def format_time(dt_value):
    if dt_value is None:
        return "-"
    if hasattr(dt_value, "strftime"):
        return dt_value.strftime("%Y-%m-%d %H:%M")
    return str(dt_value)


# Read logged-in staff identity and exact permissions from Flask's session cookie.
def get_current_admin():
    admin_id = session.get("admin_user_id")
    if admin_id is None:
        return None

    level = str(session.get("admin_level", "MODERATOR")).upper()

    return {
        "user_id": int(admin_id),
        "username": str(session.get("admin_username", "admin")),
        "email": str(session.get("admin_email", "admin@village.local")),
        "admin_level": level,
        "level_label": format_admin_level_label(level),
        "avatar": get_portrait_file(level, admin_id),
        # Clear permission flags checked by BOTH Python routes and HTML templates:
        "can_ban": level in ("SUPER_ADMIN", "GAME_ADMIN", "MODERATOR"),
        "can_delete_players": level in ("SUPER_ADMIN", "GAME_ADMIN"),
        "can_manage_staff": level == "SUPER_ADMIN",
    }


# Look up a player's newest status (strictly Active or Banned).
# ORDER BY moderation_id DESC LIMIT 1 always returns the latest row!
def get_latest_player_status(cursor, user_id):
    sql = """
        SELECT account_status, action_reason
        FROM PLAYER_MODERATION
        WHERE target_user_id = %s
        ORDER BY moderation_id DESC
        LIMIT 1
    """
    cursor.execute(sql, (user_id,))
    row = cursor.fetchone()

    if row is None:
        return "Active", ""
    if str(row["account_status"]) == "Banned":
        return "Banned", str(row["action_reason"] or "")
    return "Active", ""


# Look up simple career numbers for one player (matches, wins, best score, role).
def get_player_quick_stats(cursor, user_id):
    cursor.execute(
        "SELECT COUNT(*) AS total FROM JOINS WHERE user_id = %s",
        (user_id,),
    )
    total_matches = int(cursor.fetchone()["total"])

    cursor.execute(
        """
        SELECT
            COUNT(*) AS finished_count,
            MAX(JOINS.final_score) AS best_score,
            MIN(JOINS.final_rank) AS best_rank
        FROM JOINS
        INNER JOIN GAME_MATCH
            ON JOINS.match_id = GAME_MATCH.match_id
        WHERE JOINS.user_id = %s
          AND GAME_MATCH.status = 'FINISHED'
        """,
        (user_id,),
    )
    fin_row = cursor.fetchone()
    finished_matches = int(fin_row["finished_count"] or 0)
    best_score = int(fin_row["best_score"] or 0)
    best_rank = int(fin_row["best_rank"]) if fin_row["best_rank"] else 0

    cursor.execute(
        """
        SELECT COUNT(*) AS wins
        FROM JOINS
        INNER JOIN GAME_MATCH
            ON JOINS.match_id = GAME_MATCH.match_id
        WHERE JOINS.user_id = %s
          AND GAME_MATCH.status = 'FINISHED'
          AND JOINS.final_rank = 1
        """,
        (user_id,),
    )
    total_wins = int(cursor.fetchone()["wins"])

    cursor.execute(
        """
        SELECT ROLE.role_name, COUNT(*) AS times_used
        FROM PLAYS
        INNER JOIN ROLE
            ON PLAYS.role_id = ROLE.role_id
        WHERE PLAYS.user_id = %s
        GROUP BY ROLE.role_id, ROLE.role_name
        ORDER BY times_used DESC
        LIMIT 1
        """,
        (user_id,),
    )
    role_row = cursor.fetchone()
    favorite_role = role_row["role_name"] if role_row is not None else "Villager"

    win_rate = 0.0
    if finished_matches > 0:
        win_rate = round((total_wins * 100.0) / finished_matches, 1)

    return {
        "matches_played": total_matches,
        "finished_matches": finished_matches,
        "total_wins": total_wins,
        "win_rate": win_rate,
        "best_score": best_score,
        "best_rank": best_rank,
        "favorite_role": favorite_role,
    }


# Create the single default Super Admin (admin / admin123) only if ADMIN table is empty.
def create_default_admin_if_missing(cursor, connection):
    cursor.execute("SELECT COUNT(*) AS total FROM ADMIN")
    if int(cursor.fetchone()["total"]) > 0:
        return

    cursor.execute("SELECT user_id FROM USER WHERE username = %s", ("admin",))
    existing = cursor.fetchone()

    if existing is not None:
        admin_id = int(existing["user_id"])
    else:
        cursor.execute(
            """
            INSERT INTO USER (email, username, password_hash, is_email_verified)
            VALUES (%s, %s, %s, TRUE)
            """,
            ("admin@village.local", "admin", make_password_hash("admin123")),
        )
        admin_id = int(cursor.lastrowid)

    cursor.execute(
        "INSERT IGNORE INTO ADMIN (user_id, admin_level) VALUES (%s, 'SUPER_ADMIN')",
        (admin_id,),
    )
    connection.commit()


# =============================================================================
# 1. STAFF LOGIN & LOGOUT (Super Admin, Admin, or Moderator)
# =============================================================================

@admin_console_blueprint.route("/admin/login", methods=["GET", "POST"])
def admin_login_page():
    if get_current_admin() is not None:
        return redirect(url_for("admin_console.admin_dashboard_page"))

    error_text = ""
    typed_username = ""

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)
        create_default_admin_if_missing(cursor, connection)

        if request.method == "POST":
            typed_username = str(request.form.get("identifier", "")).strip()
            typed_password = str(request.form.get("password", ""))

            if typed_username == "" or typed_password == "":
                error_text = "Please type both username/email and password."
            else:
                cursor.execute(
                    """
                    SELECT
                        USER.user_id,
                        USER.username,
                        USER.email,
                        USER.password_hash,
                        ADMIN.admin_level
                    FROM USER
                    INNER JOIN ADMIN
                        ON USER.user_id = ADMIN.user_id
                    WHERE LOWER(USER.username) = %s
                       OR LOWER(USER.email) = %s
                    LIMIT 1
                    """,
                    (typed_username.lower(), typed_username.lower()),
                )
                admin_row = cursor.fetchone()

                if admin_row is None:
                    error_text = "Staff account not found. (Default: admin / admin123)"
                else:
                    hashed_input = make_password_hash(typed_password)
                    plain_sha256 = hashlib.sha256(typed_password.encode("utf-8")).hexdigest()

                    if admin_row["password_hash"] in (hashed_input, plain_sha256):
                        session["admin_user_id"] = int(admin_row["user_id"])
                        session["admin_username"] = str(admin_row["username"])
                        session["admin_email"] = str(admin_row["email"])
                        session["admin_level"] = str(admin_row["admin_level"])
                        return redirect(url_for("admin_console.admin_dashboard_page"))
                    else:
                        error_text = "Wrong password. Please try again."

    except Exception as err:
        error_text = "Database error: " + str(err)
    finally:
        close_database_resources(cursor, connection)

    return render_template(
        "admin/login.html",
        error_text=error_text,
        typed_username=typed_username,
    )


@admin_console_blueprint.route("/admin/logout", methods=["GET", "POST"])
def admin_logout():
    session.clear()
    flash("Signed out of Admin Panel.", "info")
    return redirect(url_for("admin_console.admin_login_page"))


# =============================================================================
# 2. DASHBOARD & DATABASE REPORTS (/admin)
# =============================================================================

@admin_console_blueprint.route("/admin", methods=["GET"])
def admin_dashboard_page():
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("SELECT COUNT(*) AS total FROM PLAYER")
        total_players = int(cursor.fetchone()["total"])

        cursor.execute("SELECT COUNT(*) AS total FROM GAME_MATCH")
        total_matches = int(cursor.fetchone()["total"])

        cursor.execute("SELECT COUNT(*) AS total FROM GAME_MATCH WHERE status = 'FINISHED'")
        finished_matches = int(cursor.fetchone()["total"])

        cursor.execute("SELECT COUNT(*) AS total, COALESCE(SUM(amount), 0) AS total_taka FROM ACTS")
        acts_totals = cursor.fetchone()
        total_acts = int(acts_totals["total"])
        total_taka_moved = int(acts_totals["total_taka"])

        # Count currently Banned players
        cursor.execute("SELECT user_id FROM PLAYER")
        all_player_ids = cursor.fetchall()
        banned_count = 0
        for p_item in all_player_ids:
            st, _reason = get_latest_player_status(cursor, int(p_item["user_id"]))
            if st == "Banned":
                banned_count = banned_count + 1

        summary = {
            "total_players": total_players,
            "total_matches": total_matches,
            "finished_matches": finished_matches,
            "total_acts": total_acts,
            "total_taka_moved": total_taka_moved,
            "banned_count": banned_count,
        }

        # Top 10 Players Leaderboard Report
        cursor.execute(
            """
            SELECT
                PLAYER.user_id,
                PLAYER.display_name,
                USER.username,
                COUNT(DISTINCT JOINS.match_id) AS matches_played,
                MAX(JOINS.final_score) AS best_score
            FROM PLAYER
            INNER JOIN USER
                ON PLAYER.user_id = USER.user_id
            LEFT JOIN JOINS
                ON PLAYER.user_id = JOINS.user_id
            GROUP BY PLAYER.user_id, PLAYER.display_name, USER.username
            ORDER BY best_score DESC, matches_played DESC
            LIMIT 10
            """
        )
        top_players = cursor.fetchall()
        for row in top_players:
            stats = get_player_quick_stats(cursor, int(row["user_id"]))
            row["total_wins"] = stats["total_wins"]
            row["best_score"] = stats["best_score"]
            row["favorite_role"] = stats["favorite_role"]
            row["avatar"] = get_portrait_file(stats["favorite_role"], row["user_id"])

        # Corruption & Action Summary Report (GROUP BY action_type)
        cursor.execute(
            """
            SELECT
                action_type,
                COUNT(*) AS total_times,
                SUM(amount) AS total_taka,
                ROUND(AVG(heat_delta), 1) AS avg_heat
            FROM ACTS
            GROUP BY action_type
            ORDER BY total_taka DESC, total_times DESC
            LIMIT 10
            """
        )
        action_report = cursor.fetchall()

        # Latest 6 Matches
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
            GROUP BY
                GAME_MATCH.match_id, GAME_MATCH.join_code,
                GAME_MATCH.mode, GAME_MATCH.status, GAME_MATCH.started_at
            ORDER BY GAME_MATCH.match_id DESC
            LIMIT 6
            """
        )
        recent_matches = cursor.fetchall()
        for m_row in recent_matches:
            m_row["started_text"] = format_time(m_row["started_at"])

        return render_template(
            "admin/dashboard.html",
            admin=admin_info,
            active_page="dashboard",
            summary=summary,
            top_players=top_players,
            action_report=action_report,
            recent_matches=recent_matches,
        )

    except Exception as err:
        flash("Could not load dashboard: " + str(err), "error")
        return render_template(
            "admin/dashboard.html",
            admin=admin_info,
            active_page="dashboard",
            summary={},
            top_players=[],
            action_report=[],
            recent_matches=[],
        )
    finally:
        close_database_resources(cursor, connection)


# =============================================================================
# 3. PLAYER STATS — SEARCH, VIEW IDENTITY, BAN/UNBAN, EDIT & DELETE
# =============================================================================

@admin_console_blueprint.route("/admin/players", methods=["GET"])
def admin_players_page():
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    search_text = str(request.args.get("q", "")).strip()
    status_filter = str(request.args.get("status", "ALL")).strip()
    if status_filter not in ("ALL", "Active", "Banned"):
        status_filter = "ALL"

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        if search_text != "":
            like_value = "%" + search_text + "%"
            cursor.execute(
                """
                SELECT
                    USER.user_id,
                    USER.username,
                    USER.email,
                    USER.created_at,
                    PLAYER.display_name
                FROM USER
                INNER JOIN PLAYER
                    ON USER.user_id = PLAYER.user_id
                WHERE PLAYER.display_name LIKE %s
                   OR USER.username LIKE %s
                   OR USER.email LIKE %s
                ORDER BY USER.user_id DESC
                """,
                (like_value, like_value, like_value),
            )
        else:
            cursor.execute(
                """
                SELECT
                    USER.user_id,
                    USER.username,
                    USER.email,
                    USER.created_at,
                    PLAYER.display_name
                FROM USER
                INNER JOIN PLAYER
                    ON USER.user_id = PLAYER.user_id
                ORDER BY USER.user_id DESC
                """
            )

        raw_players = cursor.fetchall()

        players_list = []
        for row in raw_players:
            uid = int(row["user_id"])
            status_text, reason_text = get_latest_player_status(cursor, uid)

            if status_filter != "ALL" and status_text != status_filter:
                continue

            stats = get_player_quick_stats(cursor, uid)
            row["account_status"] = status_text
            row["moderation_reason"] = reason_text
            row["matches_played"] = stats["matches_played"]
            row["total_wins"] = stats["total_wins"]
            row["best_score"] = stats["best_score"]
            row["favorite_role"] = stats["favorite_role"]
            row["created_text"] = format_time(row["created_at"])
            row["avatar"] = get_portrait_file(stats["favorite_role"], uid)
            players_list.append(row)

        return render_template(
            "admin/players.html",
            admin=admin_info,
            active_page="players",
            players=players_list,
            search_text=search_text,
            status_filter=status_filter,
        )

    except Exception as err:
        flash("Could not load players: " + str(err), "error")
        return render_template(
            "admin/players.html",
            admin=admin_info,
            active_page="players",
            players=[],
            search_text=search_text,
            status_filter=status_filter,
        )
    finally:
        close_database_resources(cursor, connection)


@admin_console_blueprint.route("/admin/players/<int:target_user_id>", methods=["GET"])
def admin_player_detail_page(target_user_id):
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT
                USER.user_id,
                USER.username,
                USER.email,
                USER.created_at,
                PLAYER.display_name
            FROM USER
            INNER JOIN PLAYER
                ON USER.user_id = PLAYER.user_id
            WHERE USER.user_id = %s
            """,
            (target_user_id,),
        )
        player = cursor.fetchone()
        if player is None:
            flash("Player not found.", "error")
            return redirect(url_for("admin_console.admin_players_page"))

        stats = get_player_quick_stats(cursor, target_user_id)
        status_text, reason_text = get_latest_player_status(cursor, target_user_id)

        player["account_status"] = status_text
        player["moderation_reason"] = reason_text
        player["created_text"] = format_time(player["created_at"])
        player["matches_played"] = stats["matches_played"]
        player["finished_matches"] = stats["finished_matches"]
        player["total_wins"] = stats["total_wins"]
        player["win_rate"] = stats["win_rate"]
        player["best_score"] = stats["best_score"]
        player["best_rank"] = stats["best_rank"]
        player["favorite_role"] = stats["favorite_role"]
        player["avatar"] = get_portrait_file(stats["favorite_role"], target_user_id)

        # Match History
        cursor.execute(
            """
            SELECT
                GAME_MATCH.match_id,
                GAME_MATCH.join_code,
                GAME_MATCH.mode,
                GAME_MATCH.status,
                GAME_MATCH.started_at,
                JOINS.final_rank,
                JOINS.final_score,
                TEAM.team_name
            FROM JOINS
            INNER JOIN GAME_MATCH
                ON JOINS.match_id = GAME_MATCH.match_id
            LEFT JOIN TEAM
                ON JOINS.match_id = TEAM.match_id
               AND JOINS.team_no = TEAM.team_no
            WHERE JOINS.user_id = %s
            ORDER BY GAME_MATCH.match_id DESC
            LIMIT 20
            """,
            (target_user_id,),
        )
        match_history = cursor.fetchall()
        for mh in match_history:
            mh["started_text"] = format_time(mh["started_at"])
            cursor.execute(
                """
                SELECT ROLE.role_name
                FROM PLAYS
                INNER JOIN ROLE ON PLAYS.role_id = ROLE.role_id
                WHERE PLAYS.user_id = %s AND PLAYS.match_id = %s
                LIMIT 1
                """,
                (target_user_id, int(mh["match_id"])),
            )
            r_row = cursor.fetchone()
            mh["role_name"] = r_row["role_name"] if r_row is not None else "Unassigned"

        # Recent Actions logged in ACTS
        cursor.execute(
            """
            SELECT
                ACTS.act_id,
                ACTS.match_id,
                ACTS.action_type,
                ACTS.amount,
                ACTS.heat_delta,
                ACTS.created_at,
                PLAYER.display_name AS target_name
            FROM ACTS
            INNER JOIN PLAYER
                ON ACTS.target_id = PLAYER.user_id
            WHERE ACTS.initiator_id = %s
            ORDER BY ACTS.act_id DESC
            LIMIT 15
            """,
            (target_user_id,),
        )
        recent_acts = cursor.fetchall()
        for act in recent_acts:
            act["created_text"] = format_time(act["created_at"])

        # Ban / Unban History
        cursor.execute(
            """
            SELECT
                PLAYER_MODERATION.moderation_id,
                PLAYER_MODERATION.account_status,
                PLAYER_MODERATION.action_reason,
                PLAYER_MODERATION.updated_at,
                USER.username AS admin_username
            FROM PLAYER_MODERATION
            INNER JOIN USER
                ON PLAYER_MODERATION.admin_user_id = USER.user_id
            WHERE PLAYER_MODERATION.target_user_id = %s
            ORDER BY PLAYER_MODERATION.moderation_id DESC
            """,
            (target_user_id,),
        )
        ban_history = cursor.fetchall()
        for mod in ban_history:
            mod["updated_text"] = format_time(mod["updated_at"])

        return render_template(
            "admin/player_detail.html",
            admin=admin_info,
            active_page="players",
            player=player,
            match_history=match_history,
            recent_acts=recent_acts,
            ban_history=ban_history,
        )

    except Exception as err:
        flash("Could not open player page: " + str(err), "error")
        return redirect(url_for("admin_console.admin_players_page"))
    finally:
        close_database_resources(cursor, connection)


# Edit Player Name & Email — ONLY Admin (GAME_ADMIN) and Super Admin allowed!
@admin_console_blueprint.route("/admin/players/<int:target_user_id>/update", methods=["POST"])
def admin_update_player(target_user_id):
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    # Permission check: Moderators cannot edit player records
    if not admin_info["can_delete_players"]:
        flash("Permission denied: Moderators can only Ban or Unban players.", "error")
        return redirect(url_for("admin_console.admin_player_detail_page", target_user_id=target_user_id))

    new_name = str(request.form.get("display_name", "")).strip()
    new_email = str(request.form.get("email", "")).strip().lower()

    if len(new_name) < 2:
        flash("Display name must be at least 2 characters.", "error")
        return redirect(url_for("admin_console.admin_player_detail_page", target_user_id=target_user_id))
    if "@" not in new_email or "." not in new_email:
        flash("Please enter a valid email address.", "error")
        return redirect(url_for("admin_console.admin_player_detail_page", target_user_id=target_user_id))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            "SELECT user_id FROM USER WHERE LOWER(email) = %s AND user_id != %s",
            (new_email, target_user_id),
        )
        if cursor.fetchone() is not None:
            flash("Another account already uses that email.", "error")
            return redirect(url_for("admin_console.admin_player_detail_page", target_user_id=target_user_id))

        cursor.execute(
            "UPDATE PLAYER SET display_name = %s WHERE user_id = %s",
            (new_name, target_user_id),
        )
        cursor.execute(
            "UPDATE USER SET email = %s WHERE user_id = %s",
            (new_email, target_user_id),
        )
        connection.commit()
        flash("Player profile updated.", "success")

    except Exception as err:
        if connection is not None:
            connection.rollback()
        flash("Update failed: " + str(err), "error")
    finally:
        close_database_resources(cursor, connection)

    return redirect(url_for("admin_console.admin_player_detail_page", target_user_id=target_user_id))


# Ban or Unban a player — Allowed for Super Admin, Admin, AND Moderator!
@admin_console_blueprint.route("/admin/players/<int:target_user_id>/moderate", methods=["POST"])
def admin_moderate_player(target_user_id):
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    # Strictly Active (Unbanned) or Banned — no Warn option!
    new_status = str(request.form.get("account_status", "Banned")).strip()
    reason_text = str(request.form.get("action_reason", "")).strip()
    return_to = str(request.form.get("return_to", "detail")).strip()

    if new_status not in ("Active", "Banned"):
        flash("Invalid status. Only Active or Banned is allowed.", "error")
        return redirect(url_for("admin_console.admin_player_detail_page", target_user_id=target_user_id))

    if reason_text == "":
        if new_status == "Banned":
            reason_text = "Account banned by " + admin_info["level_label"] + "."
        else:
            reason_text = "Account unbanned by " + admin_info["level_label"] + "."

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            INSERT INTO PLAYER_MODERATION
                (target_user_id, admin_user_id, account_status, action_reason)
            VALUES (%s, %s, %s, %s)
            """,
            (target_user_id, admin_info["user_id"], new_status, reason_text[:220]),
        )

        cursor.execute(
            """
            INSERT INTO NOTIFICATION (user_id, title_text, message_text, is_read)
            VALUES (%s, %s, %s, FALSE)
            """,
            (target_user_id, "Account " + new_status, reason_text[:240]),
        )

        connection.commit()
        if new_status == "Banned":
            flash("Player banned and blocked from game login.", "success")
        else:
            flash("Player unbanned and restored to Active.", "success")

    except Exception as err:
        if connection is not None:
            connection.rollback()
        flash("Could not update ban status: " + str(err), "error")
    finally:
        close_database_resources(cursor, connection)

    if return_to == "moderation":
        return redirect(url_for("admin_console.admin_moderation_page"))
    return redirect(url_for("admin_console.admin_player_detail_page", target_user_id=target_user_id))


# Delete Player from SQL — ONLY Admin (GAME_ADMIN) and Super Admin allowed!
@admin_console_blueprint.route("/admin/players/<int:target_user_id>/delete", methods=["POST"])
def admin_delete_player(target_user_id):
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    # Permission check: Moderators cannot delete players
    if not admin_info["can_delete_players"]:
        flash("Permission denied: Moderators can only Ban or Unban players.", "error")
        return redirect(url_for("admin_console.admin_players_page"))

    if target_user_id == admin_info["user_id"]:
        flash("You cannot delete your own logged-in account.", "error")
        return redirect(url_for("admin_console.admin_players_page"))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        # Safety check: never allow deleting a staff account from the player delete route
        cursor.execute("SELECT user_id FROM ADMIN WHERE user_id = %s", (target_user_id,))
        if cursor.fetchone() is not None:
            flash("Staff accounts cannot be deleted from the Player Stats page.", "error")
            return redirect(url_for("admin_console.admin_players_page"))

        cursor.execute(
            "DELETE FROM ACTS WHERE initiator_id = %s OR target_id = %s",
            (target_user_id, target_user_id),
        )
        cursor.execute(
            "DELETE FROM USER WHERE user_id = %s",
            (target_user_id,),
        )
        connection.commit()
        flash("Player account deleted.", "success")

    except Exception as err:
        if connection is not None:
            connection.rollback()
        flash("Delete failed: " + str(err), "error")
    finally:
        close_database_resources(cursor, connection)

    return redirect(url_for("admin_console.admin_players_page"))


# =============================================================================
# 4. MATCH REPORTS & FULL 5-PLAYER SCOREBOARDS (/admin/matches)
# =============================================================================

@admin_console_blueprint.route("/admin/matches", methods=["GET"])
def admin_matches_page():
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    status_filter = str(request.args.get("status", "ALL")).strip().upper()
    code_search = str(request.args.get("code", "")).strip().upper()
    if status_filter not in ("ALL", "FINISHED", "IN_PROGRESS", "LOBBY", "ABORTED"):
        status_filter = "ALL"

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        conditions = []
        params = []
        if status_filter != "ALL":
            conditions.append("GAME_MATCH.status = %s")
            params.append(status_filter)
        if code_search != "":
            conditions.append("GAME_MATCH.join_code LIKE %s")
            params.append("%" + code_search + "%")

        where_part = ""
        if len(conditions) > 0:
            where_part = "WHERE " + " AND ".join(conditions)

        sql = """
            SELECT
                GAME_MATCH.match_id,
                GAME_MATCH.join_code,
                GAME_MATCH.mode,
                GAME_MATCH.status,
                GAME_MATCH.treasury_total,
                GAME_MATCH.started_at,
                COUNT(DISTINCT JOINS.user_id) AS player_count
            FROM GAME_MATCH
            LEFT JOIN JOINS
                ON GAME_MATCH.match_id = JOINS.match_id
            """ + where_part + """
            GROUP BY
                GAME_MATCH.match_id, GAME_MATCH.join_code, GAME_MATCH.mode,
                GAME_MATCH.status, GAME_MATCH.treasury_total, GAME_MATCH.started_at
            ORDER BY GAME_MATCH.match_id DESC
            LIMIT 50
        """
        cursor.execute(sql, tuple(params))
        match_rows = cursor.fetchall()

        for row in match_rows:
            row["started_text"] = format_time(row["started_at"])
            cursor.execute(
                "SELECT COUNT(*) AS total_acts FROM ACTS WHERE match_id = %s",
                (int(row["match_id"]),),
            )
            row["act_count"] = int(cursor.fetchone()["total_acts"])

        return render_template(
            "admin/matches.html",
            admin=admin_info,
            active_page="matches",
            matches=match_rows,
            status_filter=status_filter,
            code_search=code_search,
        )

    except Exception as err:
        flash("Could not load matches: " + str(err), "error")
        return render_template(
            "admin/matches.html",
            admin=admin_info,
            active_page="matches",
            matches=[],
            status_filter=status_filter,
            code_search=code_search,
        )
    finally:
        close_database_resources(cursor, connection)


@admin_console_blueprint.route("/admin/matches/<int:match_id>", methods=["GET"])
def admin_match_detail_page(match_id):
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("SELECT * FROM GAME_MATCH WHERE match_id = %s", (match_id,))
        match_row = cursor.fetchone()
        if match_row is None:
            flash("Match " + str(match_id) + " not found.", "error")
            return redirect(url_for("admin_console.admin_matches_page"))
        match_row["started_text"] = format_time(match_row["started_at"])

        cursor.execute(
            """
            SELECT
                ROUND.round_no,
                ROUND.phase,
                ROUND.daily_event,
                ROUND.outcome,
                PROJECT.project_type,
                PROJECT.budget
            FROM ROUND
            INNER JOIN PROJECT
                ON ROUND.project_id = PROJECT.project_id
            WHERE ROUND.match_id = %s
            ORDER BY ROUND.round_no ASC
            """,
            (match_id,),
        )
        cycles = cursor.fetchall()

        cursor.execute(
            """
            SELECT
                JOINS.user_id,
                PLAYER.display_name,
                USER.username,
                JOINS.team_no,
                JOINS.final_rank,
                JOINS.final_score,
                TEAM.team_name
            FROM JOINS
            INNER JOIN PLAYER
                ON JOINS.user_id = PLAYER.user_id
            INNER JOIN USER
                ON PLAYER.user_id = USER.user_id
            LEFT JOIN TEAM
                ON JOINS.match_id = TEAM.match_id
               AND JOINS.team_no = TEAM.team_no
            WHERE JOINS.match_id = %s
            ORDER BY JOINS.final_rank ASC, JOINS.final_score DESC
            """,
            (match_id,),
        )
        scoreboard = cursor.fetchall()

        for seat in scoreboard:
            cursor.execute(
                """
                SELECT
                    ROLE.role_name,
                    PLAYS.pocket_cash,
                    PLAYS.hidden_cash,
                    PLAYS.heat
                FROM PLAYS
                INNER JOIN ROLE
                    ON PLAYS.role_id = ROLE.role_id
                WHERE PLAYS.match_id = %s
                  AND PLAYS.user_id = %s
                ORDER BY PLAYS.round_no DESC
                LIMIT 1
                """,
                (match_id, int(seat["user_id"])),
            )
            play_row = cursor.fetchone()
            if play_row is not None:
                seat["role_name"] = play_row["role_name"]
                seat["pocket_cash"] = int(play_row["pocket_cash"])
                seat["hidden_cash"] = int(play_row["hidden_cash"])
                seat["heat"] = float(play_row["heat"])
            else:
                seat["role_name"] = "Unassigned"
                seat["pocket_cash"] = 0
                seat["hidden_cash"] = 0
                seat["heat"] = 0.0
            seat["avatar"] = get_portrait_file(seat["role_name"], seat["user_id"])

        # Total actions logged in this match + latest 80 rows
        cursor.execute("SELECT COUNT(*) AS total FROM ACTS WHERE match_id = %s", (match_id,))
        total_acts_in_match = int(cursor.fetchone()["total"])

        cursor.execute(
            """
            SELECT
                ACTS.act_id,
                ACTS.round_no,
                ACTS.action_type,
                ACTS.amount,
                ACTS.heat_delta,
                ACTS.created_at,
                actor.display_name AS actor_name,
                target.display_name AS target_name
            FROM ACTS
            INNER JOIN PLAYER AS actor
                ON ACTS.initiator_id = actor.user_id
            INNER JOIN PLAYER AS target
                ON ACTS.target_id = target.user_id
            WHERE ACTS.match_id = %s
            ORDER BY ACTS.act_id DESC
            LIMIT 80
            """,
            (match_id,),
        )
        acts = cursor.fetchall()
        for act in acts:
            act["created_text"] = format_time(act["created_at"])

        return render_template(
            "admin/match_detail.html",
            admin=admin_info,
            active_page="matches",
            match=match_row,
            cycles=cycles,
            scoreboard=scoreboard,
            acts=acts,
            total_acts_in_match=total_acts_in_match,
        )

    except Exception as err:
        flash("Could not open match report: " + str(err), "error")
        return redirect(url_for("admin_console.admin_matches_page"))
    finally:
        close_database_resources(cursor, connection)


# Delete Match — ONLY Admin (GAME_ADMIN) and Super Admin allowed!
@admin_console_blueprint.route("/admin/matches/<int:match_id>/delete", methods=["POST"])
def admin_delete_match(match_id):
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    if not admin_info["can_delete_players"]:
        flash("Permission denied: Moderators cannot delete matches.", "error")
        return redirect(url_for("admin_console.admin_matches_page"))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("DELETE FROM GAME_MATCH WHERE match_id = %s", (match_id,))
        connection.commit()
        flash("Match " + str(match_id) + " deleted.", "success")

    except Exception as err:
        if connection is not None:
            connection.rollback()
        flash("Delete failed: " + str(err), "error")
    finally:
        close_database_resources(cursor, connection)

    return redirect(url_for("admin_console.admin_matches_page"))


# =============================================================================
# 5. BAN LOG (/admin/moderation)
# =============================================================================

@admin_console_blueprint.route("/admin/moderation", methods=["GET"])
def admin_moderation_page():
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute(
            """
            SELECT
                PLAYER_MODERATION.moderation_id,
                PLAYER_MODERATION.target_user_id,
                PLAYER_MODERATION.account_status,
                PLAYER_MODERATION.action_reason,
                PLAYER_MODERATION.updated_at,
                target_player.display_name AS target_name,
                target_user.username AS target_username,
                target_user.email AS target_email,
                admin_user.username AS admin_username
            FROM PLAYER_MODERATION
            INNER JOIN PLAYER AS target_player
                ON PLAYER_MODERATION.target_user_id = target_player.user_id
            INNER JOIN USER AS target_user
                ON PLAYER_MODERATION.target_user_id = target_user.user_id
            INNER JOIN USER AS admin_user
                ON PLAYER_MODERATION.admin_user_id = admin_user.user_id
            ORDER BY PLAYER_MODERATION.moderation_id DESC
            LIMIT 80
            """
        )
        mod_rows = cursor.fetchall()
        for row in mod_rows:
            row["updated_text"] = format_time(row["updated_at"])
            row["avatar"] = get_portrait_file(row["target_name"], row["target_user_id"])

        return render_template(
            "admin/moderation.html",
            admin=admin_info,
            active_page="moderation",
            moderation_rows=mod_rows,
        )

    except Exception as err:
        flash("Could not load ban log: " + str(err), "error")
        return render_template(
            "admin/moderation.html",
            admin=admin_info,
            active_page="moderation",
            moderation_rows=[],
        )
    finally:
        close_database_resources(cursor, connection)


# =============================================================================
# 6. STAFF ACCOUNTS — ADD / REMOVE ADMIN & MODERATOR (/admin/roles)
# =============================================================================

@admin_console_blueprint.route("/admin/roles", methods=["GET"])
def admin_roles_page():
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        # Load all staff accounts from USER joined with ADMIN
        cursor.execute(
            """
            SELECT
                USER.user_id,
                USER.username,
                USER.email,
                USER.created_at,
                ADMIN.admin_level
            FROM USER
            INNER JOIN ADMIN
                ON USER.user_id = ADMIN.user_id
            ORDER BY USER.user_id ASC
            """
        )
        admin_staff = cursor.fetchall()
        for st in admin_staff:
            st["created_text"] = format_time(st["created_at"])
            st["level_label"] = format_admin_level_label(st["admin_level"])
            st["avatar"] = get_portrait_file(st["admin_level"], st["user_id"])

        return render_template(
            "admin/roles.html",
            admin=admin_info,
            active_page="roles",
            admin_staff=admin_staff,
        )

    except Exception as err:
        flash("Could not load staff accounts: " + str(err), "error")
        return render_template(
            "admin/roles.html",
            admin=admin_info,
            active_page="roles",
            admin_staff=[],
        )
    finally:
        close_database_resources(cursor, connection)


# Add a new Admin (GAME_ADMIN) or Moderator (MODERATOR) — NEVER allows another SUPER_ADMIN!
@admin_console_blueprint.route("/admin/staff/add", methods=["POST"])
def admin_add_staff():
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    if not admin_info["can_manage_staff"]:
        flash("Permission denied: Only the Super Admin can add new staff.", "error")
        return redirect(url_for("admin_console.admin_roles_page"))

    username = str(request.form.get("username", "")).strip()
    email = str(request.form.get("email", "")).strip().lower()
    password = str(request.form.get("password", ""))
    chosen_level = str(request.form.get("admin_level", "MODERATOR")).strip().upper()

    # Hard rule: Nobody can create another SUPER_ADMIN — only GAME_ADMIN or MODERATOR!
    if chosen_level not in ("GAME_ADMIN", "MODERATOR"):
        flash("Not allowed: You can only create an Admin or a Moderator (no extra Super Admin).", "error")
        return redirect(url_for("admin_console.admin_roles_page"))

    if len(username) < 3 or " " in username:
        flash("Username must be at least 3 characters with no spaces.", "error")
        return redirect(url_for("admin_console.admin_roles_page"))
    if "@" not in email or "." not in email:
        flash("Enter a valid staff email address.", "error")
        return redirect(url_for("admin_console.admin_roles_page"))
    if len(password) < 4:
        flash("Password must be at least 4 characters.", "error")
        return redirect(url_for("admin_console.admin_roles_page"))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        # Check username & email uniqueness in USER
        cursor.execute(
            "SELECT user_id FROM USER WHERE LOWER(username) = %s OR LOWER(email) = %s",
            (username.lower(), email),
        )
        if cursor.fetchone() is not None:
            flash("That username or email is already registered.", "error")
            return redirect(url_for("admin_console.admin_roles_page"))

        # Insert into USER, then insert into ADMIN subclass
        cursor.execute(
            """
            INSERT INTO USER (email, username, password_hash, is_email_verified)
            VALUES (%s, %s, %s, TRUE)
            """,
            (email, username, make_password_hash(password)),
        )
        new_uid = int(cursor.lastrowid)

        cursor.execute(
            "INSERT INTO ADMIN (user_id, admin_level) VALUES (%s, %s)",
            (new_uid, chosen_level),
        )
        connection.commit()
        flash("Created " + format_admin_level_label(chosen_level) + " account @" + username + "!", "success")

    except Exception as err:
        if connection is not None:
            connection.rollback()
        flash("Could not add staff account: " + str(err), "error")
    finally:
        close_database_resources(cursor, connection)

    return redirect(url_for("admin_console.admin_roles_page"))


# Remove an Admin or Moderator staff account (cannot remove Super Admin!)
@admin_console_blueprint.route("/admin/staff/<int:staff_user_id>/delete", methods=["POST"])
def admin_delete_staff(staff_user_id):
    admin_info = get_current_admin()
    if admin_info is None:
        return redirect(url_for("admin_console.admin_login_page"))

    if not admin_info["can_manage_staff"]:
        flash("Permission denied: Only Super Admin can remove staff.", "error")
        return redirect(url_for("admin_console.admin_roles_page"))

    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)

        cursor.execute("SELECT admin_level FROM ADMIN WHERE user_id = %s", (staff_user_id,))
        row = cursor.fetchone()
        if row is None:
            flash("Staff account not found.", "error")
            return redirect(url_for("admin_console.admin_roles_page"))
        if str(row["admin_level"]) == "SUPER_ADMIN":
            flash("Super Admin cannot be deleted.", "error")
            return redirect(url_for("admin_console.admin_roles_page"))

        # Check if this staff member has issued any bans in PLAYER_MODERATION
        cursor.execute("SELECT COUNT(*) AS n FROM PLAYER_MODERATION WHERE admin_user_id = %s", (staff_user_id,))
        if int(cursor.fetchone()["n"]) > 0:
            # Reassign their historical ban log entries to Super Admin before removing their account
            cursor.execute(
                "UPDATE PLAYER_MODERATION SET admin_user_id = %s WHERE admin_user_id = %s",
                (admin_info["user_id"], staff_user_id),
            )

        cursor.execute("DELETE FROM USER WHERE user_id = %s", (staff_user_id,))
        connection.commit()
        flash("Staff account removed.", "success")

    except Exception as err:
        if connection is not None:
            connection.rollback()
        flash("Could not remove staff: " + str(err), "error")
    finally:
        close_database_resources(cursor, connection)

    return redirect(url_for("admin_console.admin_roles_page"))
