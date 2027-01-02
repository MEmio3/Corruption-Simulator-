# =============================================================================
# File: backend/database_connection.py
# Purpose: Connects Python to our local MySQL database using ONLY mysql.connector.
#          No ORM (no SQLAlchemy) — every query in this project is raw SQL.
# =============================================================================

import mysql.connector

# Local XAMPP MySQL settings
DB_HOST = "127.0.0.1"
DB_PORT = 3306
DB_USER = "root"
DB_PASSWORD = ""
DB_NAME = "corruption_simulator"


# Open a fresh MySQL connection (autocommit=False so we save with commit() or undo with rollback())
def open_database_connection():
    connection = mysql.connector.connect(
        host=DB_HOST,
        port=DB_PORT,
        user=DB_USER,
        password=DB_PASSWORD,
        database=DB_NAME,
        autocommit=False,
        charset="utf8mb4",
    )
    return connection


# Open a dictionary cursor so every row comes back like {"username": "maruf", "user_id": 7}
def open_dictionary_cursor(connection):
    return connection.cursor(dictionary=True)


# Safely close the cursor and connection when a route finishes
def close_database_resources(cursor, connection):
    if cursor is not None:
        try:
            cursor.close()
        except Exception:
            pass
    if connection is not None:
        try:
            connection.close()
        except Exception:
            pass
