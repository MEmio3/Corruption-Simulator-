# File: backend/database_connection.py
# Purpose: Opens clean raw MySQL connections using mysql-connector-python ONLY.
# Rule: Strictly NO ORM anywhere in this project — every query runs raw parameterized SQL.

import os
import mysql.connector
from dotenv import load_dotenv

# Load local environment settings from backend/.env if the file exists
load_dotenv(os.path.join(os.path.dirname(__file__), ".env"))


# Open and return a fresh MySQL database connection with autocommit disabled for safe transactions
def open_database_connection(use_live_pool=False):
    mysql_host_address = os.getenv("MYSQL_HOST", "127.0.0.1")
    mysql_port_number = int(os.getenv("MYSQL_PORT", "3306"))
    mysql_username = os.getenv("MYSQL_USER", "root")
    mysql_password = os.getenv("MYSQL_PASSWORD", "")
    mysql_database_name = os.getenv("MYSQL_DATABASE", "corruption_simulator")

    # Reuse local connections for short, time-sensitive match moves. Calling
    # close() returns the connection to the connector's pool after each request.
    options = {}
    if use_live_pool:
        options = {"pool_name": "village_live", "pool_size": 10, "pool_reset_session": True}
    database_connection = mysql.connector.connect(
        host=mysql_host_address,
        port=mysql_port_number,
        user=mysql_username,
        password=mysql_password,
        database=mysql_database_name,
        autocommit=False,
        charset="utf8mb4",
        collation="utf8mb4_unicode_ci",
        **options,
    )
    return database_connection


# Open a dictionary cursor so every returned MySQL row maps cleanly by column name
def open_dictionary_cursor(database_connection):
    database_cursor = database_connection.cursor(dictionary=True)
    return database_cursor


# Safely close cursor and connection without masking any earlier error
def close_database_resources(database_cursor, database_connection):
    if database_cursor is not None:
        try:
            database_cursor.close()
        except Exception:
            pass
    if database_connection is not None:
        try:
            database_connection.close()
        except Exception:
            pass
