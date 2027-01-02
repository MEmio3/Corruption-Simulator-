# =============================================================================
# File: backend/app.py
# Purpose: Main Flask web server for Corruption Simulator: Village Edition.
#          Starts Flask, connects our 5 route files (Blueprints), and listens
#          on http://127.0.0.1:5000 for both Godot and the Web Admin Panel.
# =============================================================================

import hashlib
from flask import Flask, jsonify, request

from database_connection import (
    open_database_connection,
    open_dictionary_cursor,
    close_database_resources,
)

# Import each feature file directly (simple and easy to trace!)
from demo_showcase_routes import demo_showcase_blueprint
from game_lobby_routes import game_lobby_blueprint
from match_gameplay_routes import match_gameplay_blueprint
from profile_and_leaderboard_routes import profile_and_leaderboard_blueprint
from admin_console_routes import admin_console_blueprint

# Create the Flask application
app = Flask(__name__)
app.secret_key = "corruption-simulator-local-dev-secret"

# Register all 5 feature files onto the Flask server
app.register_blueprint(demo_showcase_blueprint)
app.register_blueprint(game_lobby_blueprint)
app.register_blueprint(match_gameplay_blueprint)
app.register_blueprint(profile_and_leaderboard_blueprint)
app.register_blueprint(admin_console_blueprint)


# Simple check to test if Flask and MySQL are running properly
@app.route("/api/health", methods=["GET"])
def check_server_health():
    connection = None
    cursor = None
    try:
        connection = open_database_connection()
        cursor = open_dictionary_cursor(connection)
        cursor.execute("SELECT COUNT(*) AS role_count FROM ROLE")
        row = cursor.fetchone()
        return jsonify({
            "ok": True,
            "service": "Corruption Simulator Village Edition API",
            "database_connected": True,
            "seeded_roles": int(row["role_count"]),
        }), 200
    except Exception as err:
        return jsonify({
            "ok": False,
            "database_connected": False,
            "message": "Database connection failed.",
            "detail": str(err),
        }), 500
    finally:
        close_database_resources(cursor, connection)


# Quick helper route used by Godot practice/test scripts to get or create a local player
@app.route("/api/dev/quick_player", methods=["POST"])
def get_or_create_local_test_player():
    data = request.get_json(silent=True)
    if data is None:
        return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

    username = str(data.get("username", "")).strip()
    display_name = str(data.get("display_name", username)).strip()
    if len(username) < 2:
        return jsonify({"ok": False, "message": "Username must be at least 2 characters."}), 400

    email = username.lower() + "@village.local"
    password_hash = hashlib.sha256(("dev_" + username).encode("utf-8")).hexdigest()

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
            WHERE USER.username = %s
            """,
            (username,),
        )
        existing = cursor.fetchone()
        if existing is not None:
            return jsonify({
                "ok": True,
                "user_id": int(existing["user_id"]),
                "username": existing["username"],
                "display_name": existing["display_name"],
            }), 200

        cursor.execute(
            """
            INSERT INTO USER (email, username, password_hash, is_email_verified)
            VALUES (%s, %s, %s, TRUE)
            """,
            (email, username, password_hash),
        )
        new_user_id = int(cursor.lastrowid)

        cursor.execute(
            "INSERT INTO PLAYER (user_id, display_name) VALUES (%s, %s)",
            (new_user_id, display_name),
        )
        connection.commit()

        return jsonify({
            "ok": True,
            "user_id": new_user_id,
            "username": username,
            "display_name": display_name,
        }), 201

    except Exception as err:
        if connection is not None:
            connection.rollback()
        return jsonify({
            "ok": False,
            "message": "Could not create player.",
            "detail": str(err),
        }), 500
    finally:
        close_database_resources(cursor, connection)


# Alias kept for test scripts
application = app

# Run the local server when executing: python backend/app.py
if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000, debug=True)
