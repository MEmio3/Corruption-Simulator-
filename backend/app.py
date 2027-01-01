# File: backend/app.py
# Purpose: Main Flask API server for Corruption Simulator: Village Edition.
#          Registers Maruf's core gameplay SQL blueprints (#4, #6-#11) and automatically
#          loads Abrar's Account/Admin/Profile/Role/Notification blueprints (#1-#3, #5, #12-#13)
#          as soon as those modules are merged — ensuring zero merge conflicts!
# Rule: Raw MySQL 8 via mysql-connector-python ONLY (strictly NO ORM!).

import hashlib
import os
from flask import Flask, jsonify, request
from dotenv import load_dotenv

from database_connection import (
    open_database_connection,
    open_dictionary_cursor,
    close_database_resources,
)
from game_lobby_routes import game_lobby_blueprint
from match_gameplay_routes import match_gameplay_blueprint

load_dotenv(os.path.join(os.path.dirname(__file__), ".env"))


# Create and configure the Flask application instance
def create_flask_application():
    flask_app = Flask(__name__)
    flask_app.secret_key = os.getenv("FLASK_SECRET_KEY", "corruption-simulator-local-dev-secret")

    # Add lightweight CORS headers so Godot clients & the standalone Web Admin Console connect smoothly
    @flask_app.after_request
    def attach_cors_headers(http_response):
        http_response.headers["Access-Control-Allow-Origin"] = "*"
        http_response.headers["Access-Control-Allow-Headers"] = "Content-Type, Authorization"
        http_response.headers["Access-Control-Allow-Methods"] = "GET, POST, PUT, DELETE, OPTIONS"
        return http_response

    # Register Maruf's 7 Official CSE370 In-Game SQL Features (#4, #6, #7, #8, #9, #10, #11)
    flask_app.register_blueprint(game_lobby_blueprint)
    flask_app.register_blueprint(match_gameplay_blueprint)

    # Gracefully auto-register Abrar's blueprints & demo-showcase blueprint whenever present in backend/
    optional_blueprints = [
        ("authentication_routes", "authentication_blueprint"),
        ("demo_showcase_routes", "demo_showcase_blueprint"),
        ("admin_console_routes", "admin_console_blueprint"),
        ("profile_and_leaderboard_routes", "profile_and_leaderboard_blueprint"),
        ("role_and_notification_routes", "role_and_notification_blueprint"),
    ]
    for i in range(len(optional_blueprints)):
        module_name = optional_blueprints[i][0]
        blueprint_var_name = optional_blueprints[i][1]
        try:
            loaded_module = __import__(module_name)
            loaded_blueprint = getattr(loaded_module, blueprint_var_name, None)
            if loaded_blueprint is not None:
                flask_app.register_blueprint(loaded_blueprint)
        except ImportError:
            pass

    # Simple server & MySQL health check endpoint
    @flask_app.route("/api/health", methods=["GET"])
    def check_server_health():
        database_connection = None
        database_cursor = None
        try:
            database_connection = open_database_connection()
            database_cursor = open_dictionary_cursor(database_connection)
            database_cursor.execute("SELECT COUNT(*) AS role_count FROM ROLE")
            role_row = database_cursor.fetchone()
            return jsonify({
                "ok": True,
                "service": "Corruption Simulator Village Edition API",
                "database_connected": True,
                "seeded_roles": int(role_row["role_count"]),
            }), 200
        except Exception as error_object:
            return jsonify({
                "ok": False,
                "database_connected": False,
                "message": "Database connection failed.",
                "detail": str(error_object),
            }), 500
        finally:
            close_database_resources(database_cursor, database_connection)

    # Lightweight local quick-play player provisioning for Godot solo/LAN testing
    # (Abrar's full SMTP OTP authentication_routes.py handles production signup & login)
    @flask_app.route("/api/dev/quick_player", methods=["POST"])
    def get_or_create_local_test_player():
        request_payload = request.get_json(silent=True)
        if request_payload is None:
            return jsonify({"ok": False, "message": "Invalid JSON request body."}), 400

        username_text = str(request_payload.get("username", "")).strip()
        display_name_text = str(request_payload.get("display_name", username_text)).strip()
        if len(username_text) < 2:
            return jsonify({"ok": False, "message": "Username must be at least 2 characters."}), 400

        email_address = username_text.lower() + "@village.local"
        password_digest = hashlib.sha256(("dev_" + username_text).encode("utf-8")).hexdigest()

        database_connection = None
        database_cursor = None
        try:
            database_connection = open_database_connection()
            database_cursor = open_dictionary_cursor(database_connection)

            find_user_sql = (
                "SELECT user_account.user_id, user_account.username, player_profile.display_name "
                "FROM USER AS user_account "
                "INNER JOIN PLAYER AS player_profile "
                "    ON user_account.user_id = player_profile.user_id "
                "WHERE user_account.username = %s"
            )
            database_cursor.execute(find_user_sql, (username_text,))
            existing_row = database_cursor.fetchone()
            if existing_row is not None:
                return jsonify({
                    "ok": True,
                    "user_id": int(existing_row["user_id"]),
                    "username": existing_row["username"],
                    "display_name": existing_row["display_name"],
                }), 200

            insert_user_sql = (
                "INSERT INTO USER (email, username, password_hash, is_email_verified) "
                "VALUES (%s, %s, %s, TRUE)"
            )
            database_cursor.execute(insert_user_sql, (email_address, username_text, password_digest))
            created_user_id = database_cursor.lastrowid

            insert_player_sql = (
                "INSERT INTO PLAYER (user_id, display_name) VALUES (%s, %s)"
            )
            database_cursor.execute(insert_player_sql, (created_user_id, display_name_text))
            database_connection.commit()

            return jsonify({
                "ok": True,
                "user_id": int(created_user_id),
                "username": username_text,
                "display_name": display_name_text,
            }), 201

        except Exception as error_object:
            if database_connection is not None:
                database_connection.rollback()
            return jsonify({
                "ok": False,
                "message": "Could not provision local test player.",
                "detail": str(error_object),
            }), 500
        finally:
            close_database_resources(database_cursor, database_connection)

    return flask_app


application = create_flask_application()

if __name__ == "__main__":
    listen_host = os.getenv("FLASK_HOST", "127.0.0.1")
    listen_port = int(os.getenv("FLASK_PORT", "5000"))
    debug_enabled = os.getenv("FLASK_DEBUG", "true").lower() == "true"
    application.run(host=listen_host, port=listen_port, debug=debug_enabled)
