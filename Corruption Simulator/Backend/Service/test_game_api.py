"""End-to-end integration test for Corruption Simulator MySQL 8.4 + Flask API.

Starts local.py in a subprocess (using real MySQL 8.4.4 on port 33470),
exercises /auth and all /game/* endpoints, verifies all 13 3NF MySQL tables,
and shuts down cleanly without deleting any existing accounts.
"""
import json
import subprocess
import sys
import time
import urllib.request
from pathlib import Path
import mysql.connector

BASE = "http://127.0.0.1:33700"
SERVICE_DIR = Path(__file__).resolve().parent
ACCOUNTS_DIR = SERVICE_DIR.parent / ".accounts"


def post(path, payload):
    req = urllib.request.Request(
        BASE + path,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=8) as resp:
        return json.loads(resp.read().decode("utf-8"))


def wait_for_server():
    for _ in range(60):
        try:
            res = post("/auth", {"action": "session", "token": "probe"})
            if isinstance(res, dict):
                return True
        except Exception:
            time.sleep(0.5)
    return False


def main():
    proc = subprocess.Popen([sys.executable, str(SERVICE_DIR / "local.py")])
    try:
        if not wait_for_server():
            raise RuntimeError("Flask + MySQL 8.4 local service did not respond in time.")
        print("SERVER_UP: MySQL 8.4.4 + Flask on 127.0.0.1:33700")

        # 1. Register or log in test account (preserves existing accounts)
        auth = post("/auth", {
            "action": "register",
            "name": "qa370player",
            "email": "qa370player@example.test",
            "password": "TestPassword123!",
        })
        if "token" not in auth:
            auth = post("/auth", {
                "action": "login",
                "name": "qa370player",
                "password": "TestPassword123!",
            })
        assert "token" in auth, f"Auth failed: {auth}"
        token = auth["token"]
        print("AUTH_OK:", auth["name"])

        # 2. Host starts a DUOS Team match & deals secret random role (Team Padma vs Team Meghna!)
        st = post("/game/start_match", {"token": token, "game_mode": "Duos"})
        assert st.get("ok") and len(st["teams"]) == 2, f"start_match Duos failed: {st}"
        match_id = st["match"]["match_id"]
        join_code = st["match"]["join_code"]
        host_role_r1 = st["player"]["role_name"]
        assert st["player"]["team_no"] == 1 and st["player"]["team_name"] == "Team Padma"
        print(f"DUOS_MATCH_OK: id={match_id} code={join_code} host={st['player']['team_name']} role={host_role_r1}")

        # 2b. Second player joins the SAME Duos match -> balanced into Team 2 (Team Meghna) with DISTINCT secret role!
        auth2 = post("/auth", {
            "action": "register",
            "name": "qa370friend",
            "email": "qa370friend@example.test",
            "password": "FriendPassword123!",
        })
        if "token" not in auth2:
            auth2 = post("/auth", {"action": "login", "name": "qa370friend", "password": "FriendPassword123!"})
        assert "token" in auth2, f"Friend auth failed: {auth2}"
        token2 = auth2["token"]

        st2 = post("/game/join_match", {"token": token2, "join_code": join_code})
        assert st2.get("ok") and st2["match"]["match_id"] == match_id, f"join_match failed: {st2}"
        friend_role_r1 = st2["player"]["role_name"]
        assert friend_role_r1 != host_role_r1, f"Duplicate role dealt: {host_role_r1} == {friend_role_r1}"
        assert st2["player"]["team_no"] == 2 and st2["player"]["team_name"] == "Team Meghna"
        print(f"DUOS_JOIN_OK: friend={st2['player']['team_name']} distinct_role={friend_role_r1}")

        # 3. Host submits tender bid with thick envelope (Tk 1,000)
        st = post("/game/submit_bid", {
            "token": token, "match_id": match_id, "round_no": 1,
            "price": 68000, "promised_quality": "Steel", "envelope": 1000,
        })
        assert st.get("ok") and len(st["bids"]) == 1 and st["bids"][0]["thick_card"] is True, f"bid failed: {st}"
        print(f"BID_OK: price={st['bids'][0]['price']} thick_card={st['bids'][0]['thick_card']} heat={st['player']['suspicion']}")

        # 4. Both teams act -> Friend swaps Bamboo twice & deposits into Team Meghna's shared team.vault_cash!
        for tok, who, act in [
            (token, "padma", "Build with Steel"),
            (token2, "meghna", "Swap Steel for Bamboo"),
            (token2, "meghna", "Swap Steel for Bamboo"),
            (token2, "meghna", "Stash Cash in Vault"),
            (token, "padma", "Report to Hotline 106"),
        ]:
            st = post("/game/action", {"token": tok, "match_id": match_id, "round_no": 1, "action_type": act})
            assert st.get("ok"), f"action {act} failed: {st}"
            p = st["player"]
            print(f"ACTION_OK ({who:6s}): {act:22s} | pocket={p['pocket_cash']:6d} | team_vault={p['team_vault_cash']:6d} | heat={p['suspicion']:3d} | integrity={st['bridge_integrity']}%")

        # Verify Team Meghna's shared vault_cash in team table equals Tk 41,000
        meghna_team = next(t for t in st["teams"] if t["team_no"] == 2)
        assert meghna_team["vault_cash"] == 41000, f"Expected Team Meghna vault 41000, got {meghna_team}"

        # 5. Judgment Day Round 1 (Collapsed at 33%, can_next_round=True!)
        st = post("/game/judgment_day", {"token": token, "match_id": match_id, "round_no": 1})
        assert st.get("ok") and "judgment" in st, f"judgment_day failed: {st}"
        j = st["judgment"]
        assert j["outcome"] == "Collapsed" and j["can_next_round"] is True and len(j["teams"]) == 2
        print(f"JUDGMENT_R1_OK: outcome={j['outcome']} | top_team={j['teams'][0]['team_name']} (Tk {j['teams'][0]['vault_cash']})")

        # 6. Advance to Round 2 -> Distinct map (City Junction), rotated ruling team (1->2), reshuffled roles, -10 Heat decay!
        r2_host = post("/game/next_round", {"token": token, "match_id": match_id})
        assert r2_host.get("ok") and r2_host["match"]["round_no"] == 2, f"next_round failed: {r2_host}"
        assert r2_host["match"]["map_name"] != "River Village" and r2_host["match"]["ruling_team_no"] == 2
        assert r2_host["player"]["role_name"] != host_role_r1
        r2_friend = post("/game/state", {"token": token2, "match_id": match_id, "round_no": 2})
        assert r2_friend["player"]["suspicion"] == 40, f"Expected friend heat decay 50->40, got {r2_friend['player']['suspicion']}"
        print(f"NEXT_ROUND_OK: round=2 map={r2_host['match']['map_name']} ruling_team={r2_host['match']['ruling_team_no']} host_new_role={r2_host['player']['role_name']} friend_heat_decayed={r2_friend['player']['suspicion']}")

        # 7. Live CSC 370 SQL Ledger Report (/game/db_report)
        rep = post("/game/db_report", {"token": token, "match_id": match_id})
        assert rep.get("ok") and len(rep["table_counts"]) == 13 and len(rep["rounds"]) == 2 and len(rep["action_summary"]) >= 4
        print(f"DB_REPORT_OK: rounds={len(rep['rounds'])} teams={len(rep['teams'])} grouped_actions={len(rep['action_summary'])} bids={len(rep['bids'])}")

        # 6. Verify all 13 3NF tables directly inside MySQL 8.4
        app_pw = (ACCOUNTS_DIR / "app_password").read_text().strip()
        conn = mysql.connector.connect(user="village", password=app_pw, host="127.0.0.1", port=33470, database="corruption")
        cur = conn.cursor()
        cur.execute("SHOW TABLES")
        tables = sorted(r[0] for r in cur.fetchall())
        cur.execute("SELECT COUNT(*) FROM game_map")
        map_cnt = cur.fetchone()[0]
        cur.execute("SELECT COUNT(*) FROM game_role")
        role_cnt = cur.fetchone()[0]
        cur.execute("SELECT COUNT(*) FROM game_action WHERE match_id = %s", (match_id,))
        act_cnt = cur.fetchone()[0]
        conn.close()

        print(f"MYSQL84_TABLES ({len(tables)}): {tables}")
        print(f"MYSQL84_COUNTS: maps={map_cnt}, roles={role_cnt}, logged_actions_this_match={act_cnt}")
        assert len(tables) == 13, f"Expected 13 3NF tables, got {len(tables)}"
        assert map_cnt == 8 and role_cnt == 10 and act_cnt == 6
        print("MYSQL84_GAME_API_PASS")
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=8)
        except subprocess.TimeoutExpired:
            proc.kill()
        subprocess.run(["taskkill", "/F", "/IM", "mysqld.exe"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


if __name__ == "__main__":
    main()
