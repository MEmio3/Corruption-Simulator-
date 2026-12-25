"""Simple beginner-readable Flask API for Corruption Simulator gameplay (MySQL 8.4).

Uses straightforward parameterized SQL queries (SELECT, INSERT, UPDATE, JOIN, GROUP BY)
against all 13 normalized 3NF tables in Backend/Database/GameTables.sql.
"""
import random
import string
import time
from flask import request

# Action rules for River Village stations (plain dictionary, easy to read and tune)
STATION_ACTIONS = {
    "Build with Steel": {
        "cash_delta": 8000,
        "suspicion_delta": 0,
        "advance_stage": True,
        "message": "Delivered genuine steel rods to the bridge (+Tk 8,000).",
    },
    "Swap Steel for Bamboo": {
        "cash_delta": 18000,
        "suspicion_delta": 25,
        "advance_stage": True,
        "message": "Swapped steel rods for painted bamboo (+Tk 18,000, +25 Heat).",
    },
    "Sell Stolen Rods": {
        "cash_delta": 12000,
        "suspicion_delta": 20,
        "advance_stage": False,
        "message": "Sold diverted steel rods at Scrap Yard (+Tk 12,000, +20 Heat).",
    },
    "Stash Cash in Vault": {
        "cash_delta": 0,
        "suspicion_delta": 0,
        "stash_all": True,
        "message": "Moved all pocket taka safely into vault savings.",
    },
    "Report to Hotline 106": {
        "cash_delta": 4000,
        "suspicion_delta": -10,
        "use_photo": True,
        "message": "Filed evidence tip on Hotline 106 (+Tk 4,000, -10 Heat).",
    },
    "Inspect & Stamp": {
        "cash_delta": 6000,
        "suspicion_delta": -5,
        "advance_stage": False,
        "message": "Completed fair material test & stamp (+Tk 6,000, -5 Heat).",
    },
    "Take Bribe Stamp": {
        "cash_delta": 14000,
        "suspicion_delta": 25,
        "advance_stage": False,
        "message": "Approved weak mix without testing (+Tk 14,000, +25 Heat).",
    },
    "Audit Raid Check": {
        "cash_delta": 0,
        "suspicion_delta": 0,
        "audit_check": True,
        "message": "Audit office inspected your pocket balance.",
    },
}

BUILD_STAGES = ["Foundation", "Frame", "Deck", "Complete"]
DAILY_EVENTS = [
    "Monsoon Tide Approaching",
    "Surprise District Audit",
    "Brick Kiln Shortage",
    "Newspaper Front Page Rumour",
    "VIP Motorcade Visit",
    "Grand Opening Inspection",
]
ALL_13_TABLES = [
    "account", "admin", "player", "game_match", "team", "membership",
    "game_map", "game_round", "game_role", "participation", "bid",
    "project_section", "game_action",
]


def register_game_routes(app, sessions, connect):
    """Attach gameplay endpoints to the existing Flask app from auth.py."""

    def get_logged_in_user(data):
        token = data.get("token", "")
        if not isinstance(token, str) or token == "":
            return None
        user = sessions.get(token)
        if not user or time.time() >= user["expires"]:
            sessions.pop(token, None)
            return None
        return user

    def make_join_code():
        letters = string.ascii_uppercase + string.digits
        return "RV" + "".join(random.choice(letters) for _ in range(4))

    def ensure_player_row(cursor, user_id, username):
        cursor.execute("SELECT user_id FROM player WHERE user_id = %s", (user_id,))
        if cursor.fetchone() is None:
            cursor.execute("INSERT INTO player (user_id, display_name) VALUES (%s, %s)", (user_id, username))

    def pick_unused_role(cursor, match_id, round_no, prefer_different_from=None):
        cursor.execute(
            "SELECT role_id FROM participation WHERE match_id = %s AND round_no = %s",
            (match_id, round_no),
        )
        used_roles = {r[0] for r in cursor.fetchall()}
        cursor.execute("SELECT role_id FROM game_role ORDER BY role_id")
        all_roles = [r[0] for r in cursor.fetchall()]

        unused_core = [rid for rid in all_roles if rid <= 5 and rid not in used_roles]
        unused_any = [rid for rid in all_roles if rid not in used_roles]
        pool = unused_core if unused_core else (unused_any if unused_any else all_roles)

        # When reshuffling between rounds, prefer giving the player a different role than last round
        if prefer_different_from is not None and len(pool) > 1:
            different_pool = [rid for rid in pool if rid != prefer_different_from]
            if different_pool:
                pool = different_pool
        return random.choice(pool) if pool else 2

    def fetch_match_state(cursor, match_id, round_no, user_id):
        # 1. Match and round overview (simple JOIN with game_map)
        cursor.execute(
            """
            SELECT m.match_id, m.join_code, m.game_mode, m.match_status,
                   r.round_no, r.ruling_team_no, r.phase, r.daily_event, r.budget, r.outcome,
                   mp.map_name, mp.project_type, mp.opening_test
            FROM game_match m
            JOIN game_round r ON m.match_id = r.match_id
            JOIN game_map mp ON r.map_id = mp.map_id
            WHERE m.match_id = %s AND r.round_no = %s
            """,
            (match_id, round_no),
        )
        mr = cursor.fetchone()
        if mr is None:
            return {"message": "Match round not found."}

        # 2. This player's secret role, wallet, heat, and team (if Duos)
        cursor.execute(
            """
            SELECT p.pocket_cash, p.hidden_cash, p.suspicion, p.photos_left, p.stars,
                   gr.role_id, gr.role_name, gr.role_type, gr.special_power,
                   pl.display_name, mem.team_no
            FROM participation p
            JOIN game_role gr ON p.role_id = gr.role_id
            JOIN player pl ON p.user_id = pl.user_id
            JOIN membership mem ON mem.match_id = p.match_id AND mem.user_id = p.user_id
            WHERE p.match_id = %s AND p.round_no = %s AND p.user_id = %s
            """,
            (match_id, round_no, user_id),
        )
        me = cursor.fetchone()

        # 3. Team vaults (populated in Duos/team mode; empty list in Solo)
        cursor.execute(
            """
            SELECT team_no, team_name, vault_cash
            FROM team
            WHERE match_id = %s
            ORDER BY vault_cash DESC, team_no ASC
            """,
            (match_id,),
        )
        teams = []
        my_team_name = ""
        my_team_vault = 0
        for row in cursor.fetchall():
            teams.append({"team_no": row[0], "team_name": row[1], "vault_cash": row[2]})
            if me is not None and me[10] == row[0]:
                my_team_name = row[1]
                my_team_vault = row[2]

        # 4. Current bridge build stage
        cursor.execute(
            """
            SELECT section_name, build_stage, bidder_id
            FROM project_section
            WHERE match_id = %s AND round_no = %s
            ORDER BY section_name
            """,
            (match_id, round_no),
        )
        sections = [
            {"section_name": row[0], "build_stage": row[1], "bidder_id": row[2]}
            for row in cursor.fetchall()
        ]

        # 5. Public tender board (hides exact envelope bribe behind thick_card boolean)
        cursor.execute(
            """
            SELECT pl.display_name, b.price, b.promised_quality, (b.envelope > 0) AS thick_card, b.sample_result
            FROM bid b
            JOIN player pl ON b.bidder_id = pl.user_id
            WHERE b.match_id = %s AND b.round_no = %s
            ORDER BY b.price ASC
            """,
            (match_id, round_no),
        )
        bids = [
            {
                "bidder": row[0],
                "price": row[1],
                "promised_quality": row[2],
                "thick_card": bool(row[3]),
                "sample_result": row[4],
            }
            for row in cursor.fetchall()
        ]

        # 6. Last 6 actions logged in MySQL for this round
        cursor.execute(
            """
            SELECT pl.display_name, a.action_type, a.amount, a.suspicion_delta, a.success
            FROM game_action a
            JOIN player pl ON a.initiator_id = pl.user_id
            WHERE a.match_id = %s AND a.round_no = %s
            ORDER BY a.action_id DESC
            LIMIT 6
            """,
            (match_id, round_no),
        )
        recent_actions = [
            {
                "actor": row[0],
                "action_type": row[1],
                "amount": row[2],
                "suspicion_delta": row[3],
                "success": bool(row[4]),
            }
            for row in cursor.fetchall()
        ]

        # 7. Calculate bridge integrity from real Steel vs Bamboo actions logged in game_action
        cursor.execute(
            """
            SELECT action_type, COUNT(*)
            FROM game_action
            WHERE match_id = %s AND round_no = %s AND success = TRUE
              AND action_type IN ('Build with Steel', 'Swap Steel for Bamboo')
            GROUP BY action_type
            """,
            (match_id, round_no),
        )
        steel_count = 0
        bamboo_count = 0
        for row in cursor.fetchall():
            if row[0] == "Build with Steel":
                steel_count = row[1]
            elif row[0] == "Swap Steel for Bamboo":
                bamboo_count = row[1]

        integrity = 100
        if steel_count + bamboo_count > 0:
            integrity = int(round((steel_count * 100.0) / (steel_count + bamboo_count)))

        player_info = None
        if me is not None:
            player_info = {
                "pocket_cash": me[0],
                "hidden_cash": me[1],
                "suspicion": me[2],
                "photos_left": me[3],
                "stars": me[4],
                "role_id": me[5],
                "role_name": me[6],
                "role_type": me[7],
                "special_power": me[8],
                "display_name": me[9],
                "team_no": me[10],
                "team_name": my_team_name,
                "team_vault_cash": my_team_vault,
            }

        return {
            "ok": True,
            "match": {
                "match_id": mr[0],
                "join_code": mr[1],
                "game_mode": mr[2],
                "match_status": mr[3],
                "round_no": mr[4],
                "ruling_team_no": mr[5],
                "phase": mr[6],
                "daily_event": mr[7],
                "budget": mr[8],
                "outcome": mr[9],
                "map_name": mr[10],
                "project_type": mr[11],
                "opening_test": mr[12],
            },
            "player": player_info,
            "teams": teams,
            "sections": sections,
            "bids": bids,
            "recent_actions": recent_actions,
            "bridge_integrity": integrity,
            "steel_count": steel_count,
            "bamboo_count": bamboo_count,
        }

    @app.post("/game/start_match")
    def start_match():
        """Create a Solo or Duos match, seed teams if Duos, deal a secret random role, and start Round 1."""
        data = request.get_json(silent=True) or {}
        user = get_logged_in_user(data)
        if user is None:
            return {"message": "Sign in again."}

        game_mode = data.get("game_mode", "Solo")
        if game_mode not in ("Solo", "Duos", "Trios", "Squads"):
            game_mode = "Solo"

        with connect() as db:
            cursor = db.cursor()
            ensure_player_row(cursor, user["id"], user["name"])

            join_code = make_join_code()
            cursor.execute(
                "INSERT INTO game_match (join_code, game_mode, match_status, started_at) VALUES (%s, %s, %s, NOW())",
                (join_code, game_mode, "Playing"),
            )
            match_id = cursor.lastrowid

            # Create two rival teams in Duos mode (using the 3NF team table!)
            host_team_no = None
            ruling_team_no = None
            if game_mode == "Duos":
                cursor.execute(
                    "INSERT INTO team (match_id, team_no, team_name, vault_cash) VALUES (%s, 1, 'Team Padma', 0), (%s, 2, 'Team Meghna', 0)",
                    (match_id, match_id),
                )
                host_team_no = 1
                ruling_team_no = 1

            cursor.execute(
                "INSERT INTO membership (match_id, user_id, team_no) VALUES (%s, %s, %s)",
                (match_id, user["id"], host_team_no),
            )

            cursor.execute(
                """
                INSERT INTO game_round (match_id, round_no, map_id, ruling_team_no, phase, daily_event, budget)
                VALUES (%s, 1, 1, %s, 'Build & Scheme', %s, 80000)
                """,
                (match_id, ruling_team_no, DAILY_EVENTS[0]),
            )

            dealt_role_id = pick_unused_role(cursor, match_id, 1)
            cursor.execute(
                """
                INSERT INTO participation (match_id, round_no, user_id, role_id, pocket_cash, hidden_cash, suspicion, photos_left, stars)
                VALUES (%s, 1, %s, %s, 5000, 0, 0, 3, 0)
                """,
                (match_id, user["id"], dealt_role_id),
            )

            cursor.execute(
                """
                INSERT INTO project_section (match_id, round_no, section_name, bidder_id, build_stage)
                VALUES (%s, 1, 'Whole bridge', NULL, 'Foundation')
                """,
                (match_id,),
            )

            db.commit()
            return fetch_match_state(cursor, match_id, 1, user["id"])

    @app.post("/game/join_match")
    def join_match():
        """Join an existing match by join_code, balance into teams if Duos, and deal a distinct secret role."""
        data = request.get_json(silent=True) or {}
        user = get_logged_in_user(data)
        if user is None:
            return {"message": "Sign in again."}

        join_code = str(data.get("join_code", "")).strip().upper()
        if join_code == "":
            return {"message": "Enter a match join code."}

        with connect() as db:
            cursor = db.cursor()
            ensure_player_row(cursor, user["id"], user["name"])

            cursor.execute("SELECT match_id, game_mode FROM game_match WHERE join_code = %s", (join_code,))
            row = cursor.fetchone()
            if row is None:
                return {"message": "Match code not found."}
            match_id, game_mode = row

            cursor.execute("SELECT MAX(round_no) FROM game_round WHERE match_id = %s", (match_id,))
            round_no = cursor.fetchone()[0] or 1

            # Add membership if not already joined (balance Team 1 vs Team 2 in Duos)
            cursor.execute(
                "SELECT user_id FROM membership WHERE match_id = %s AND user_id = %s",
                (match_id, user["id"]),
            )
            if cursor.fetchone() is None:
                assigned_team = None
                if game_mode == "Duos":
                    cursor.execute(
                        "SELECT team_no, COUNT(*) FROM membership WHERE match_id = %s AND team_no IS NOT NULL GROUP BY team_no",
                        (match_id,),
                    )
                    counts = {1: 0, 2: 0}
                    for trow in cursor.fetchall():
                        counts[trow[0]] = trow[1]
                    assigned_team = 1 if counts[1] <= counts[2] else 2
                cursor.execute(
                    "INSERT INTO membership (match_id, user_id, team_no) VALUES (%s, %s, %s)",
                    (match_id, user["id"], assigned_team),
                )

            cursor.execute(
                "SELECT role_id FROM participation WHERE match_id = %s AND round_no = %s AND user_id = %s",
                (match_id, round_no, user["id"]),
            )
            if cursor.fetchone() is None:
                dealt_role_id = pick_unused_role(cursor, match_id, round_no)
                cursor.execute(
                    """
                    INSERT INTO participation (match_id, round_no, user_id, role_id, pocket_cash, hidden_cash, suspicion, photos_left, stars)
                    VALUES (%s, %s, %s, %s, 5000, 0, 0, 3, 0)
                    """,
                    (match_id, round_no, user["id"], dealt_role_id),
                )

            db.commit()
            return fetch_match_state(cursor, match_id, round_no, user["id"])

    @app.post("/game/next_round")
    def next_round():
        """Advance to the next round (2..6), pick an unused map, rotate ruling team, reshuffle roles, decay Heat by 10."""
        data = request.get_json(silent=True) or {}
        user = get_logged_in_user(data)
        if user is None:
            return {"message": "Sign in again."}

        match_id = int(data.get("match_id", 0))
        with connect() as db:
            cursor = db.cursor()
            cursor.execute("SELECT game_mode FROM game_match WHERE match_id = %s", (match_id,))
            mrow = cursor.fetchone()
            if mrow is None:
                return {"message": "Match not found."}
            game_mode = mrow[0]

            cursor.execute("SELECT MAX(round_no) FROM game_round WHERE match_id = %s", (match_id,))
            curr_round = cursor.fetchone()[0] or 1
            if curr_round >= 6:
                return {"message": "All 6 rounds of this match are complete! Start a new match."}

            new_round = curr_round + 1

            # Pick the next map_id not yet used in this match (satisfies UNIQUE (match_id, map_id)!)
            cursor.execute("SELECT map_id FROM game_round WHERE match_id = %s", (match_id,))
            used_maps = {r[0] for r in cursor.fetchall()}
            cursor.execute("SELECT map_id FROM game_map ORDER BY map_id")
            next_map_id = next((r[0] for r in cursor.fetchall() if r[0] not in used_maps), new_round)

            ruling_team = None
            if game_mode == "Duos":
                ruling_team = 1 if (new_round % 2 == 1) else 2

            event_text = DAILY_EVENTS[(new_round - 1) % len(DAILY_EVENTS)]
            cursor.execute(
                """
                INSERT INTO game_round (match_id, round_no, map_id, ruling_team_no, phase, daily_event, budget)
                VALUES (%s, %s, %s, %s, 'Build & Scheme', %s, %s)
                """,
                (match_id, new_round, next_map_id, ruling_team, event_text, 80000 + (new_round - 1) * 10000),
            )
            cursor.execute("UPDATE game_match SET match_status = 'Playing' WHERE match_id = %s", (match_id,))

            # Reshuffle roles for every enrolled player, carrying forward protected wealth and decaying Heat by 10!
            cursor.execute("SELECT user_id FROM membership WHERE match_id = %s ORDER BY user_id", (match_id,))
            member_ids = [r[0] for r in cursor.fetchall()]

            for uid in member_ids:
                cursor.execute(
                    "SELECT role_id, pocket_cash, hidden_cash, suspicion FROM participation WHERE match_id = %s AND round_no = %s AND user_id = %s",
                    (match_id, curr_round, uid),
                )
                prev = cursor.fetchone()
                prev_role = prev[0] if prev else None
                next_pocket = (prev[1] if prev else 0) + 5000
                next_hidden = prev[2] if prev else 0
                next_susp = max(0, (prev[3] if prev else 0) - 10)  # Heat decays by 10 per Game-logic.md!

                new_role_id = pick_unused_role(cursor, match_id, new_round, prefer_different_from=prev_role)
                cursor.execute(
                    """
                    INSERT INTO participation (match_id, round_no, user_id, role_id, pocket_cash, hidden_cash, suspicion, photos_left, stars)
                    VALUES (%s, %s, %s, %s, %s, %s, %s, 3, 0)
                    """,
                    (match_id, new_round, uid, new_role_id, next_pocket, next_hidden, next_susp),
                )

            cursor.execute(
                """
                INSERT INTO project_section (match_id, round_no, section_name, bidder_id, build_stage)
                VALUES (%s, %s, 'Whole bridge', NULL, 'Foundation')
                """,
                (match_id, new_round),
            )

            db.commit()
            state = fetch_match_state(cursor, match_id, new_round, user["id"])
            state["notice"] = f"Round {new_round}/6 started! Secret roles reshuffled & Heat decayed by -10."
            return state

    @app.post("/game/submit_bid")
    def submit_bid():
        """Submit a tender bid at the Tea Stall (optional bribe envelope)."""
        data = request.get_json(silent=True) or {}
        user = get_logged_in_user(data)
        if user is None:
            return {"message": "Sign in again."}

        match_id = int(data.get("match_id", 0))
        round_no = int(data.get("round_no", 1))
        price = int(data.get("price", 68000))
        quality = str(data.get("promised_quality", "Steel"))
        envelope = max(0, int(data.get("envelope", 0)))

        if price <= 0 or quality not in ("Steel", "Mixed", "Budget"):
            return {"message": "Invalid bid price or quality."}

        with connect() as db:
            cursor = db.cursor()
            cursor.execute(
                "SELECT pocket_cash, suspicion FROM participation WHERE match_id = %s AND round_no = %s AND user_id = %s",
                (match_id, round_no, user["id"]),
            )
            prow = cursor.fetchone()
            if prow is None:
                return {"message": "You are not enrolled in this round."}
            if envelope > prow[0]:
                return {"message": "Not enough pocket taka for that bribe envelope."}

            cursor.execute(
                "SELECT bidder_id FROM bid WHERE match_id = %s AND round_no = %s AND bidder_id = %s",
                (match_id, round_no, user["id"]),
            )
            if cursor.fetchone() is None:
                cursor.execute(
                    """
                    INSERT INTO bid (match_id, round_no, bidder_id, price, promised_quality, envelope, sample_result)
                    VALUES (%s, %s, %s, %s, %s, %s, 'Submitted')
                    """,
                    (match_id, round_no, user["id"], price, quality, envelope),
                )
            else:
                cursor.execute(
                    """
                    UPDATE bid
                    SET price = %s, promised_quality = %s, envelope = %s
                    WHERE match_id = %s AND round_no = %s AND bidder_id = %s
                    """,
                    (price, quality, envelope, match_id, round_no, user["id"]),
                )

            susp_add = 10 if envelope > 0 else 0
            new_cash = prow[0] - envelope
            new_susp = min(100, prow[1] + susp_add)
            cursor.execute(
                "UPDATE participation SET pocket_cash = %s, suspicion = %s WHERE match_id = %s AND round_no = %s AND user_id = %s",
                (new_cash, new_susp, match_id, round_no, user["id"]),
            )

            cursor.execute(
                """
                UPDATE project_section
                SET bidder_id = %s
                WHERE match_id = %s AND round_no = %s AND section_name = 'Whole bridge' AND bidder_id IS NULL
                """,
                (user["id"], match_id, round_no),
            )

            cursor.execute(
                """
                INSERT INTO game_action (match_id, round_no, initiator_id, target_id, action_type, amount, success, suspicion_delta)
                VALUES (%s, %s, %s, NULL, 'Submit Tender Bid', %s, TRUE, %s)
                """,
                (match_id, round_no, user["id"], price, susp_add),
            )
            db.commit()

            state = fetch_match_state(cursor, match_id, round_no, user["id"])
            if envelope > 0:
                state["notice"] = "Bid submitted with a thick bribe envelope (+10 Heat)."
            else:
                state["notice"] = "Clean tender bid submitted at Tea Stall."
            return state

    @app.post("/game/action")
    def perform_action():
        """Log a corruption or legitimate station action to MySQL and update player, team vault, and bridge state."""
        data = request.get_json(silent=True) or {}
        user = get_logged_in_user(data)
        if user is None:
            return {"message": "Sign in again."}

        match_id = int(data.get("match_id", 0))
        round_no = int(data.get("round_no", 1))
        action_type = str(data.get("action_type", ""))
        if action_type not in STATION_ACTIONS:
            return {"message": "Unknown station action."}

        rule = STATION_ACTIONS[action_type]

        with connect() as db:
            cursor = db.cursor()
            cursor.execute(
                """
                SELECT p.pocket_cash, p.hidden_cash, p.suspicion, p.photos_left, mem.team_no
                FROM participation p
                JOIN membership mem ON mem.match_id = p.match_id AND mem.user_id = p.user_id
                WHERE p.match_id = %s AND p.round_no = %s AND p.user_id = %s
                """,
                (match_id, round_no, user["id"]),
            )
            prow = cursor.fetchone()
            if prow is None:
                return {"message": "Player not found in this match round."}

            pocket_cash, hidden_cash, suspicion, photos_left, team_no = prow
            amount = rule["cash_delta"]
            susp_delta = rule["suspicion_delta"]
            notice = rule["message"]

            if rule.get("use_photo"):
                if photos_left <= 0:
                    return {"message": "No evidence photos left this round!"}
                photos_left -= 1

            if rule.get("stash_all"):
                if pocket_cash <= 0:
                    return {"message": "No pocket taka to stash right now."}
                amount = pocket_cash
                if team_no is not None:
                    # Duos Team Mode: deposit directly into the shared team.vault_cash (never a second score!)
                    cursor.execute(
                        "UPDATE team SET vault_cash = vault_cash + %s WHERE match_id = %s AND team_no = %s",
                        (amount, match_id, team_no),
                    )
                    notice = f"Deposited Tk {amount:,} into your Team Vault (shared team.vault_cash)!"
                else:
                    hidden_cash += pocket_cash
                    notice = f"Stashed Tk {amount:,} safely into your hidden personal vault!"
                pocket_cash = 0
            elif rule.get("audit_check"):
                if suspicion >= 70:
                    fine = pocket_cash // 2
                    pocket_cash -= fine
                    amount = fine
                    susp_delta = -20
                    suspicion = max(0, suspicion - 20)
                    notice = f"AUDIT RAID! High Heat caught you — confiscated Tk {fine:,} pocket cash (vault stayed safe)."
                else:
                    notice = "Audit clean! Your Heat is below 70 — you walked past the VIP cell."
            else:
                pocket_cash = max(0, pocket_cash + amount)
                suspicion = max(0, min(100, suspicion + susp_delta))

            cursor.execute(
                """
                UPDATE participation
                SET pocket_cash = %s, hidden_cash = %s, suspicion = %s, photos_left = %s
                WHERE match_id = %s AND round_no = %s AND user_id = %s
                """,
                (pocket_cash, hidden_cash, suspicion, photos_left, match_id, round_no, user["id"]),
            )

            if rule.get("advance_stage"):
                cursor.execute(
                    "SELECT build_stage FROM project_section WHERE match_id = %s AND round_no = %s AND section_name = 'Whole bridge'",
                    (match_id, round_no),
                )
                srow = cursor.fetchone()
                if srow is not None and srow[0] in BUILD_STAGES:
                    idx = BUILD_STAGES.index(srow[0])
                    next_stage = BUILD_STAGES[min(idx + 1, len(BUILD_STAGES) - 1)]
                    cursor.execute(
                        "UPDATE project_section SET build_stage = %s WHERE match_id = %s AND round_no = %s AND section_name = 'Whole bridge'",
                        (next_stage, match_id, round_no),
                    )

            cursor.execute(
                """
                INSERT INTO game_action (match_id, round_no, initiator_id, target_id, action_type, amount, success, suspicion_delta)
                VALUES (%s, %s, %s, NULL, %s, %s, TRUE, %s)
                """,
                (match_id, round_no, user["id"], action_type, amount, susp_delta),
            )

            db.commit()
            state = fetch_match_state(cursor, match_id, round_no, user["id"])
            state["notice"] = notice
            return state

    @app.post("/game/state")
    def game_state():
        data = request.get_json(silent=True) or {}
        user = get_logged_in_user(data)
        if user is None:
            return {"message": "Sign in again."}
        match_id = int(data.get("match_id", 0))
        round_no = int(data.get("round_no", 1))
        with connect() as db:
            return fetch_match_state(db.cursor(), match_id, round_no, user["id"])

    @app.post("/game/judgment_day")
    def judgment_day():
        """Compute Judgment Day verdict from real MySQL actions, save round outcome & final_score."""
        data = request.get_json(silent=True) or {}
        user = get_logged_in_user(data)
        if user is None:
            return {"message": "Sign in again."}
        match_id = int(data.get("match_id", 0))
        round_no = int(data.get("round_no", 1))

        with connect() as db:
            cursor = db.cursor()
            state = fetch_match_state(cursor, match_id, round_no, user["id"])
            if not state.get("ok"):
                return state

            integrity = state["bridge_integrity"]
            if integrity >= 60:
                outcome = "Passed"
                verdict = "The truck & wedding party crossed safely! Society survived."
            elif integrity >= 40:
                outcome = "Cracked"
                verdict = "The deck CRACKED under the truck! Public outrage erupted at the Hearing Hall."
            else:
                outcome = "Collapsed"
                verdict = "THE BRIDGE COLLAPSED INTO THE RIVER! Exposed bamboo poles triggered Scandal!"

            cursor.execute(
                "UPDATE game_round SET phase = 'Judgment Day', outcome = %s WHERE match_id = %s AND round_no = %s",
                (outcome, match_id, round_no),
            )
            if round_no >= 6:
                cursor.execute("UPDATE game_match SET match_status = 'Completed' WHERE match_id = %s", (match_id,))

            cursor.execute(
                """
                SELECT p.user_id, pl.display_name, gr.role_name, p.pocket_cash, p.hidden_cash, p.suspicion, mem.team_no
                FROM participation p
                JOIN player pl ON p.user_id = pl.user_id
                JOIN game_role gr ON p.role_id = gr.role_id
                JOIN membership mem ON mem.match_id = p.match_id AND mem.user_id = p.user_id
                WHERE p.match_id = %s AND p.round_no = %s
                """,
                (match_id, round_no),
            )
            scoreboard = []
            for row in cursor.fetchall():
                uid, dname, rname, pocket, hidden, susp, tno = row
                score = hidden + (0 if susp >= 100 else pocket)
                cursor.execute(
                    "UPDATE membership SET final_score = %s WHERE match_id = %s AND user_id = %s",
                    (score, match_id, uid),
                )
                scoreboard.append({
                    "display_name": dname,
                    "role_name": rname,
                    "pocket_cash": pocket,
                    "hidden_cash": hidden,
                    "suspicion": susp,
                    "team_no": tno,
                    "final_score": score,
                })

            scoreboard.sort(key=lambda item: (-item["final_score"], item["suspicion"]))
            db.commit()

            state = fetch_match_state(cursor, match_id, round_no, user["id"])
            state["judgment"] = {
                "outcome": outcome,
                "verdict": verdict,
                "round_no": round_no,
                "can_next_round": round_no < 6,
                "scoreboard": scoreboard,
                "teams": state.get("teams", []),
            }
            return state

    @app.post("/game/db_report")
    def db_report():
        """Live CSC 370 MySQL 8.4 Audit & Ledger Report using plain SELECT, JOIN, and GROUP BY queries."""
        data = request.get_json(silent=True) or {}
        user = get_logged_in_user(data)
        if user is None:
            return {"message": "Sign in again."}
        match_id = int(data.get("match_id", 0))

        with connect() as db:
            cursor = db.cursor()

            # 1. Live row counts across all 13 normalized 3NF tables
            table_counts = {}
            for tbl in ALL_13_TABLES:
                cursor.execute(f"SELECT COUNT(*) FROM {tbl}")
                table_counts[tbl] = cursor.fetchone()[0]

            # 2. Match round history (game_round JOIN game_map)
            cursor.execute(
                """
                SELECT r.round_no, mp.map_name, r.phase, r.budget, r.outcome
                FROM game_round r
                JOIN game_map mp ON r.map_id = mp.map_id
                WHERE r.match_id = %s
                ORDER BY r.round_no ASC
                """,
                (match_id,),
            )
            rounds = [
                {"round_no": r[0], "map_name": r[1], "phase": r[2], "budget": r[3], "outcome": r[4] or "In Progress"}
                for r in cursor.fetchall()
            ]

            # 3. Aggregated actions across this match (GROUP BY query like 03_example.sql!)
            cursor.execute(
                """
                SELECT action_type, COUNT(*) AS times_done, SUM(amount) AS total_taka, SUM(suspicion_delta) AS total_heat
                FROM game_action
                WHERE match_id = %s AND success = TRUE
                GROUP BY action_type
                ORDER BY total_taka DESC
                """,
                (match_id,),
            )
            action_summary = [
                {"action_type": r[0], "count": r[1], "total_taka": int(r[2] or 0), "total_heat": int(r[3] or 0)}
                for r in cursor.fetchall()
            ]

            # 4. Team Vault standings
            cursor.execute(
                "SELECT team_no, team_name, vault_cash FROM team WHERE match_id = %s ORDER BY vault_cash DESC, team_no ASC",
                (match_id,),
            )
            teams = [{"team_no": r[0], "team_name": r[1], "vault_cash": r[2]} for r in cursor.fetchall()]

            # 5. Public tender bids across this match (never leaking private envelope amounts)
            cursor.execute(
                """
                SELECT b.round_no, pl.display_name, b.price, b.promised_quality, (b.envelope > 0) AS thick_card
                FROM bid b
                JOIN player pl ON b.bidder_id = pl.user_id
                WHERE b.match_id = %s
                ORDER BY b.round_no ASC, b.price ASC
                """,
                (match_id,),
            )
            bids = [
                {"round_no": r[0], "bidder": r[1], "price": r[2], "quality": r[3], "thick_card": bool(r[4])}
                for r in cursor.fetchall()
            ]

            return {
                "ok": True,
                "table_counts": table_counts,
                "rounds": rounds,
                "action_summary": action_summary,
                "teams": teams,
                "bids": bids,
            }
