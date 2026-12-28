# Corruption Simulator — Coding Style & Simplicity Constitution

> **Purpose:** Every developer and AI assistant writing code for **Corruption Simulator** (Godot 4 GDScript, Python Flask backend, MySQL CSE370 queries, and HTML/CSS/JavaScript for the Web Admin Console) **MUST** follow this guide strictly. Adapted directly from the project author's personal coding style (`my_coding_style_md.txt`) and explicit project engineering rules.

---

## 1. Core Philosophy: Beginner-Friendly, Clean, Minimalistic & Readable

1. **Write for a Beginner Developer to Read and Defend in Viva:**
   - Every file must be simple, step-by-step, flat, and easy to explain line-by-line during a CSE370 database course presentation.
   - Never use clever tricks, compressed one-liners, metaprogramming, decorators beyond basic Flask `@app.route(...)`, or complex design-pattern boilerplate.
2. **Framework Stack (Fixed — Do Not Substitute):**
   - **3D Game Engine:** Godot 4 (`GDScript`)
   - **Backend & Web Admin Server:** Python 3 (`Flask`) + simple `HTML / CSS / Vanilla JavaScript`
   - **Database:** **MySQL 8.x ONLY** using **`mysql-connector-python`** with **raw parameterized SQL queries** (normalized CSE370 3NF relational schema)
   - **STRICT NO-ORM RULE (ZERO EXCEPTIONS):** **NEVER** use SQLAlchemy, Flask-SQLAlchemy, Peewee, Tortoise ORM, Prisma, or any other ORM library! Every database operation MUST execute plain, simple, parameterized MySQL SQL directly through `mysql.connector` (`database_cursor.execute(...)`).
   - **Email OTP Service:** Python standard library `smtplib` + `email.message.EmailMessage`
3. **Strict Abstraction Law (CRITICAL — ZERO EXCEPTIONS):**
   - **NEVER** display SQL queries, database table names (`USER`, `PLAYS`, `ACTS`, `JOINS`), column names (`treasury_total`, `heat_delta`), raw MySQL errors, or course names (`CSE370`) anywhere inside the Godot game client, HUD, Login screen, Lobby, or player-facing UI messages.
   - Players see ONLY clean, immersive in-game language (e.g., *"Check your email and password."*, *"Match saved!"*, *"Connecting to Village_Map_corruption..."*).
   - All SQL queries live strictly inside the Python Flask backend (`backend/`), completely hidden behind clean JSON HTTP endpoints.

---

## 2. Variable Naming Rules (NO Short Abbreviations!)

**Every variable, function, parameter, and node name MUST use full, plain, descriptive words explaining exactly what it stores or does.**

| Forbidden Short Form | Required Full Descriptive Name | Why |
| :--- | :--- | :--- |
| `btn`, `login_btn` | `login_button`, `forgot_password_button` | Full noun describes exact UI element |
| `lbl`, `msg` | `status_message_label`, `error_message_text` | Clear role in screen layout |
| `pos`, `vel`, `rot` | `player_position`, `player_velocity`, `building_rotation` | No cryptic math shorthands |
| `usr`, `pwd`, `eml` | `username_text`, `password_text`, `user_email_address` | Unambiguous meaning |
| `cnt`, `num`, `amt` | `player_count`, `bribe_amount_taka`, `retry_attempt_count` | Self-documenting units & purpose |
| `db`, `cur`, `res` | `database_connection`, `database_cursor`, `query_result_rows` | Clear database workflow |
| `req`, `resp`, `tok` | `http_request_node`, `server_response_data`, `session_token` | Zero guesswork |
| `st`, `col`, `w`, `h` | `panel_style_box`, `button_background_color`, `panel_width`, `panel_height` | Readable by beginners |

### Allowed Standard Exceptions
- Simple index loop counters ONLY: `i`, `j`, `k` (e.g., `for i in range(len(player_list)):`).
- Standard simple temporary swap variable: `temporary_item` or `temp` inside a manual swap block.

---

## 3. Mandatory Commenting Rule ("Comments in Everything")

Every code file written for this project MUST include clear, plain-English comments:
1. **File Header Comment:** 2–4 lines at the top of every `.gd`, `.py`, `.sql`, and `.js` file explaining what the file handles.
2. **Function Header Comment:** 1–2 lines above every function describing what it receives, what it does, and what it returns.
3. **Section / Step Comments:** Short inline comments above every logical block (validation, database query, UI creation, physics check, HTTP call).
4. Explain *why* a step exists in simple everyday language — avoid academic jargon.

---

## 4. Forbidden Complex Language Features vs. Required Simple Alternatives

| Avoid (Too Complex / Hard to Read) | Use Instead (Simple & Beginner-Friendly) |
| :--- | :--- |
| Ternary expressions (`a if cond else b`, `cond ? a : b`) | Full explicit `if` / `else` blocks |
| Lambdas & anonymous arrow chains (`sorted(..., key=lambda x: ...)`) | Named helper functions and simple `for` loops / manual bubble sort |
| Nested list/dict comprehensions (`[x for y in z if ...]`) | Explicit `result_list = []` + `for i in range(...):` + `.append(...)` |
| Built-in complex multi-key sorts where manual sorting is clearer | Simple manual **bubble sort** using a `temporary_item` variable |
| God-functions (200+ lines stuffed into one function) | Break into small, focused helper functions with descriptive names |
| `switch` / `match` statements with complex pattern matching | Plain `if` / `elif` / `else` chains |
| Complex SQL (CTEs `WITH`, Window Functions `OVER()`, nested subqueries inside `SELECT`) | Simple single-purpose `SELECT ... FROM ... WHERE ...`, basic 1-level `JOIN`, simple `GROUP BY` and `ORDER BY` |
| **ANY ORM library** (`SQLAlchemy`, `Flask-SQLAlchemy`, `Peewee`, ORM model classes) | **Raw parameterized MySQL SQL** executed directly via `mysql-connector-python` (`%s` placeholders) |
| Deep OOP inheritance hierarchies / abstract factories / metaclasses | Plain flat scripts, simple dictionaries, simple Godot Node scripts |

---

## 5. Language-Specific Code Examples (Gold Standard)

### 5.1 Python Flask + Raw MySQL (`mysql-connector-python`, NO ORM) Example
```python
# File: backend/authentication_routes.py
# Purpose: Handles player sign-up OTP emails, login verification, and password reset.
# Rule: Uses raw MySQL queries via mysql-connector-python ONLY (strictly NO ORM!).

import mysql.connector


# Fetch one user record from MySQL using raw parameterized SQL (zero ORM!)
def find_user_by_email(database_connection, user_email_address):
    database_cursor = database_connection.cursor()
    sql_query_text = (
        "SELECT user_id, username, email, password_hash, is_email_verified "
        "FROM USER "
        "WHERE email = %s"
    )
    database_cursor.execute(sql_query_text, (user_email_address,))
    found_user_row = database_cursor.fetchone()
    database_cursor.close()
    return found_user_row


def sort_leaderboard_by_score(player_score_list):
    # Sort players from highest score to lowest score using simple bubble sort
    total_players = len(player_score_list)
    for i in range(total_players - 1):
        for j in range(total_players - 1 - i):
            current_score = player_score_list[j]["final_score"]
            next_score = player_score_list[j + 1]["final_score"]
            if current_score < next_score:
                # Swap the two player records using a temporary variable
                temporary_record = player_score_list[j]
                player_score_list[j] = player_score_list[j + 1]
                player_score_list[j + 1] = temporary_record
    return player_score_list
```

### 5.2 Godot 4 GDScript Example
```gdscript
# File: godot_client/scripts/player_stash_controller.gd
# Purpose: Handles banking Pocket Cash into the player's Hidden Stash over 4 seconds.

extends Node

# Track how long the player has held the Interact key at the stash
var stash_hold_seconds = 0.0
var required_stash_hold_seconds = 4.0
var pocket_cash_taka = 0
var hidden_stash_taka = 0

# Called every physics frame while the player stands inside the stash area
func update_stash_banking(delta_seconds, is_interact_key_held):
	if pocket_cash_taka <= 0:
		# Nothing in pockets to bank right now
		stash_hold_seconds = 0.0
		return

	if is_interact_key_held == true:
		# Increase the hold timer smoothly
		stash_hold_seconds = stash_hold_seconds + delta_seconds
		if stash_hold_seconds >= required_stash_hold_seconds:
			# Move all pocket cash safely into the hidden stash
			hidden_stash_taka = hidden_stash_taka + pocket_cash_taka
			pocket_cash_taka = 0
			stash_hold_seconds = 0.0
	else:
		# Reset the timer if the player lets go early
		stash_hold_seconds = 0.0
```

### 5.3 Simple CSE370 SQL Query Example
```sql
-- Purpose: Fetch top 10 players ordered by total wins (simple 1-table SELECT)
-- Note: Executed ONLY inside Python Flask backend; NEVER shown in Godot UI.
SELECT
    player_profile.display_name,
    COUNT(match_membership.match_id) AS total_matches_played,
    SUM(CASE WHEN match_membership.final_rank = 1 THEN 1 ELSE 0 END) AS total_wins
FROM PLAYER AS player_profile
JOIN JOINS AS match_membership
    ON player_profile.user_id = match_membership.user_id
GROUP BY player_profile.user_id, player_profile.display_name
ORDER BY total_wins DESC
LIMIT 10;
```

### 5.4 Java / C-Style Brace Reference (If Ever Writing Java/C# Helpers)
When writing curly-brace languages (Java, JS helper blocks if preferred, or shaders), place opening braces cleanly on their own line (Allman style), keep `if(condition)` clean, break calculations into clear steps, and never hide logic in dense one-liners. For Python and GDScript, always follow clean 4-space indentation so the interpreter and Godot parser never fail.
