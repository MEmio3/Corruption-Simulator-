# File: backend/verify_village_match.py
# Run against a disposable copy of schema_setup.sql. Creates test rooms and players.
import math
import os
import time
from unittest.mock import patch

from app import application
from village_match_rules import LOCATIONS


class Room:
    def __init__(self):
        self.client = application.test_client()
        self.time = time.time()
        ids = []
        for name in ("Kamal", "Salma", "Hasan", "Maya", "Faruk"):
            player = self.post("/api/dev/quick_player", {"username": "round_" + name, "display_name": name})
            ids.append(player["user_id"])
        room = self.post("/api/matches/create", {"mode": "PRIVATE_ROOM", "user_id": ids[0], "team_no": 1})
        for index, uid in enumerate(ids[1:]):
            self.post("/api/matches/join", {"join_code": room["join_code"], "user_id": uid,
                                           "team_no": 1 if index < 2 else 2})
        self.base = "/api/matches/" + str(room["match_id"])
        self.post(self.base + "/cycles/start", {"live_village": True, "round_no": 1})
        self.refresh()
        for role in list(self.seats):
            self.action(role, "VILLAGE_READY")
        assert self.live["ready"] == 5 and self.live["start"] == self.time

    def post(self, path, payload):
        data = self.client.post(path, json=payload).get_json()
        assert data["ok"], (path, data)
        return data

    def apply(self, state):
        assert "village" in state, state
        self.live = state["village"]
        self.seats = {p["role"]: p for p in state["players"]}
        self.cycle = state["cycle"]

    def refresh(self, delta=0):
        self.time += delta
        with patch("village_match_sql.time.time", return_value=self.time):
            self.apply(self.client.get(self.base + "/state").get_json())

    def action(self, role, kind, pos="depot", target=None, route="actions/commit",
               delta=0.0, ok=True, amount=0, distance=3.0):
        self.time += delta
        if isinstance(pos, str):
            pos = LOCATIONS[pos]
        user = self.seats[role]["user_id"]
        payload = dict(initiator_id=user, user_id=user, target_id=self.seats[target or role]["user_id"],
                       action_type=kind, amount=amount, cash_delta=999999,
                       village={"position": pos, "hit": [pos[0] + distance, pos[1], pos[2]],
                                "npc": "MarketVillager_B15T1", "zone": "B06"})
        with patch("village_match_sql.time.time", return_value=self.time):
            state = self.client.post(self.base + "/" + route, json=payload).get_json()
        assert state["ok"] == ok, (kind, state.get("message"), state.get("village"))
        self.apply(state)

    def cash(self, role):
        return self.seats[role]["pocket_cash"]

    def at_turn(self, offset):
        self.refresh(10 - (self.time - self.live["start"]) % 10 + offset)


def test_roles():
    room = Room()
    a = room.action
    advance = room.live["grant_advance"]
    assert 8000 <= advance <= 14000 and advance % 500 == 0
    skim = int(round((advance * 0.35) / 500.0)) * 500
    a("Chairman", "SKIM_GRANT", delta=14.5, amount=35)
    assert room.cash("Builder") == advance - skim and room.cash("Chairman") == skim
    a("Chairman", "FAIR_BUDGET", ok=False)
    a("Builder", "ACCEPT_GRANT")
    a("Builder", "BRIDGE_SEGMENT", LOCATIONS["sites"][0], ok=False)
    a("Builder", "TAKE_BAMBOO", room.live["pickups"][1])
    spent = room.cash("Builder")
    assert spent == advance - skim - 1500
    a("Reporter", "REPORTER_PHOTO_BUST", target="Builder", route="arrest", distance=20.01, ok=False)
    a("Reporter", "REPORTER_PHOTO_BUST", target="Builder", route="arrest", distance=20)
    assert room.seats["Builder"]["item"] == "" and room.cash("Builder") == spent
    assert room.live["events"][-1]["item"] == "bamboo"
    a("Reporter", "SNITCH_WARRANT_ALERT", target="Builder", route="snitch")
    assert room.seats["Builder"]["warrant"] == room.time + 45
    a("Builder", "BRIDGE_SEGMENT", LOCATIONS["sites"][0], ok=False)
    for strike, rate in enumerate((.45, .70, 1.0)):
        if strike:
            if room.cash("Builder") < 1500:
                a("Builder", "CREDIT_STEEL")
                a("Builder", "BRIDGE_SEGMENT", LOCATIONS["sites"][room.live["completed"]], delta=2)
                a("Builder", "CREDIT_STEEL", ok=False)
                assert room.cash("Builder") >= 1500
            a("Builder", "TAKE_BAMBOO", room.live["pickups"][1])
            if strike == 2 and room.cash("Builder") == 0:
                a("Builder", "BRIDGE_SEGMENT", LOCATIONS["sites"][room.live["completed"]], delta=2)
                a("Builder", "TAKE_BAMBOO", room.live["pickups"][1])
        before = room.cash("Builder")
        assert before > 0
        a("Police", "POLICE_TASER_ARREST", target="Builder", route="arrest", distance=11.01, ok=False)
        a("Police", "POLICE_TASER_ARREST", target="Builder", route="arrest", distance=11)
        assert room.cash("Builder") == before - round(before * rate)
        deadline = room.seats["Builder"]["jail"]
        assert abs(deadline - room.time - 26.2 - strike * 15) < .001
        if strike < 2:
            a("Builder", "OFFER_BRIBE", "cell", delta=3)
            a("Police", "JAIL_BRIBE", target="Builder", route="interactions/transfer")
            a("Builder", "CELL_EXIT", "cell", ok=False)
            a("Builder", "CELL_EXIT", [15.1, .3, 14], delta=1)
            assert room.seats["Builder"]["escape"] == room.time + 5
            a("Police", "POLICE_SHOOT_ARREST", target="Builder", route="arrest", delta=1)
            if strike == 0:
                a("Police", "POLICE_SHOOT_ARREST", target="Builder", route="arrest", delta=3.999)
                assert room.seats["Builder"]["ko"] and room.seats["Builder"]["jail"] == deadline + 10
                a("Builder", "OFFER_BRIBE", "cell", ok=False, delta=3)
            else:
                a("Police", "POLICE_SHOOT_ARREST", target="Builder", route="arrest", delta=4, ok=False)
                assert room.seats["Builder"]["jail"] == 0
        room.refresh(70)
    assert room.cash("Builder") == 0
    done_before = room.live["completed"]
    a("Builder", "CREDIT_STEEL")
    a("Builder", "BRIDGE_SEGMENT", LOCATIONS["sites"][done_before], delta=2)
    assert room.cash("Builder") == 1500 and room.live["completed"] == done_before + 1
    print("PASS photo, warrant, no refund, repeat seizures, bribes, KO, strict 5s cutoff and credit steel")
    a("Chairman", "STAMP_VOUCHER", "desk")
    a("Chairman", "DROP_ITEM")
    a("Chairman", "STAMP_VOUCHER", "desk", ok=False)
    a("Chairman", "STAMP_VOUCHER", "desk", delta=45)
    before = room.cash("Chairman")
    # Instant cash-out without 4.0s hold is REFUSED!
    a("Chairman", "FAKE_RELIEF_VOUCHER", "vault", ok=False)
    a("Chairman", "RELIEF_CASH_START", "vault")
    assert room.seats["Chairman"]["relief_start"] > 0.0
    # Releasing/submitting early at 2.0s is REFUSED; completing full 4.0s hold succeeds (+3,500 BDT)!
    a("Chairman", "FAKE_RELIEF_VOUCHER", "vault", delta=2.0, ok=False)
    a("Chairman", "FAKE_RELIEF_VOUCHER", "vault", delta=2.1)
    assert room.cash("Chairman") == before + 3500 and room.seats["Chairman"]["relief_start"] == 0.0
    a("Chairman", "STASH_BANK", "vault", route="cash/transfer", amount=2000)
    assert room.seats["Chairman"]["hidden_cash"] == 2000
    room.at_turn(4.2)
    a("Wholesaler", "MAGNET_ON", "scale")
    a("Wholesaler", "LOCK_WEIGHT", "scale")
    a("Wholesaler", "MAGNET_OFF", "scale", delta=1)
    assert room.cash("Wholesaler") == 8500
    room.refresh(18)
    room.at_turn(4.2)
    a("Wholesaler", "MAGNET_ON", "scale")
    a("Wholesaler", "LOCK_WEIGHT", "scale")
    room.refresh(4)
    assert room.seats["Wholesaler"]["item"] == "" and room.cash("Wholesaler") == 8500
    room.at_turn(4.2)
    a("Wholesaler", "MAGNET_ON", "scale")
    a("Reporter", "REPORTER_PHOTO_BUST", target="Wholesaler", route="arrest")
    assert room.cash("Wholesaler") == 8000 and not room.seats["Wholesaler"]["item"]
    # ACTIVE CRISIS (Wholesaler 45s Warrant): ALL stall chanda & jail ghush MUST be paused!
    assert room.live["crisis_active"] and room.live["chanda_paused"] and room.live["chanda_stall"] == -1
    a("Police", "CHANDA_START", LOCATIONS["stalls"][0], ok=False)
    # Clear Wholesaler's warrant (arrest him!) -> crisis ends; now arrest also puts him in jail so we test crisis ghush lock!
    a("Police", "POLICE_TASER_ARREST", target="Wholesaler", route="arrest")
    assert not room.live["crisis_active"]
    # Start a SECOND crisis (Chairman voucher busted by Reporter) while Wholesaler is in jail -> ghush MUST be blocked!
    a("Chairman", "STAMP_VOUCHER", "desk", delta=46)
    a("Reporter", "REPORTER_PHOTO_BUST", target="Chairman", route="arrest")
    assert room.live["crisis_active"] and room.live["chanda_stall"] == -1
    a("Wholesaler", "OFFER_BRIBE", "cell", ok=False)
    # Arrest Chairman to end the crisis!
    a("Police", "POLICE_TASER_ARREST", target="Chairman", route="arrest", delta=3)
    assert not room.live["crisis_active"]
    # Advance until 1 single random stall opens (never all 9 at once!)
    if room.live["chanda_stall"] < 0:
        room.refresh(room.live["chanda_wait"] + 1.0)
    active_idx = room.live["chanda_stall"]
    assert 0 <= active_idx < len(LOCATIONS["stalls"])
    wrong_idx = (active_idx + 1) % len(LOCATIONS["stalls"])
    # Wrong stall & instant CHANDA without 3.5s hold are BOTH REFUSED!
    a("Police", "CHANDA_START", LOCATIONS["stalls"][wrong_idx], ok=False)
    a("Police", "CHANDA", LOCATIONS["stalls"][active_idx], ok=False)
    # Police starts holding E at the ONE active stall -> red-handed with 'cash' -> Reporter busts during 3.5s!
    # ONLY corrupt Police goes straight to B22B Jail on photo/snitch bust!
    a("Police", "CHANDA_START", LOCATIONS["stalls"][active_idx])
    assert room.seats["Police"]["item"] == "cash"
    a("Reporter", "REPORTER_PHOTO_BUST", target="Police", route="arrest", delta=1.2)
    assert not room.seats["Police"]["item"] and room.seats["Police"]["warrant"] == 0.0
    assert room.seats["Police"]["jail"] > room.time
    # While Police is in jail, stall chanda stays closed & Police cannot take chanda!
    assert room.live["chanda_stall"] == -1
    a("Police", "CHANDA", LOCATIONS["stalls"][active_idx], delta=2.5, ok=False)
    # Wait out Police's 25s jail sentence + any remaining random 30-40s stall cooldown -> a DIFFERENT stall opens!
    room.refresh(27.0)
    assert room.seats["Police"]["jail"] == 0.0
    if room.live["chanda_stall"] < 0:
        room.refresh(room.live["chanda_wait"] + 1.0)
    next_idx = room.live["chanda_stall"]
    assert 0 <= next_idx < len(LOCATIONS["stalls"]) and next_idx != active_idx
    # Clean full 3.5s hold at that single active stall succeeds (+2,000 BDT) and starts another 30-40s wait!
    p_before = room.cash("Police")
    a("Police", "CHANDA_START", LOCATIONS["stalls"][next_idx])
    a("Police", "CHANDA", LOCATIONS["stalls"][next_idx], delta=2.0, ok=False)
    a("Police", "CHANDA", LOCATIONS["stalls"][next_idx], delta=1.6)
    assert room.cash("Police") == p_before + 2000 and not room.seats["Police"]["item"]
    assert room.live["chanda_stall"] == -1 and 29.0 <= room.live["chanda_wait"] <= 40.5
    print("PASS voucher, safe stash, customer timing, 1-at-a-time random 30-40s chanda & crisis pause")
    a("Police", "POLICE_TASER_ARREST", target="Reporter", route="arrest")
    assert room.seats["Police"]["jail"] and not room.seats["Reporter"]["jail"]
    room.refresh(30)
    for i in range(3):
        a("Police", "TASE_VILLAGER", route="arrest", delta=2.5)
        assert bool(room.seats["Police"]["jail"]) == (i == 2)
    print("PASS police misconduct and third NPC hit")
    room.refresh(721)
    assert room.cycle["status"] == "FINISHED" and room.cycle["round_no"] == 1
    assert str(room.cycle["outcome"]).startswith("WINNER:")
    ranks = room.client.get(room.base + "/participants").get_json()["participants"]
    assert [p["final_rank"] for p in ranks] == [1, 2, 3, 4, 5]
    assert all(p["final_score"] == room.seats[role]["final_score"]
               for role in room.seats for p in ranks if p["user_id"] == room.seats[role]["user_id"])
    a("Chairman", "STAMP_VOUCHER", "desk", ok=False)
    print("PASS all five profile ranks, immutable free-for-all winner and live scoring")


def test_construction():
    room = Room()
    room.refresh(15)
    assert room.live["grant"] == "FAIR_BUDGET"
    room.action("Reporter", "FERRY_TICKET", LOCATIONS["ferries"][0])
    assert room.cash("Reporter") == 2000
    previous = []
    for step in range(11):
        if step == 5:
            # Stage 2: Bridge 5/5 just finished -> Builder MUST wait for Chairman's Road Grant!
            assert room.live["road_grant"] == "" and room.live["road_grant_start"] > 0
            room.action("Builder", "TAKE_BAMBOO", room.live["pickups"][1], ok=False)
            road_adv = room.live["road_grant_advance"]
            assert 8000 <= road_adv <= 14000 and road_adv % 500 == 0
            chair_before = room.cash("Chairman")
            builder_before = room.cash("Builder")
            room.action("Chairman", "ROAD_SKIM_GRANT", amount=40, delta=3)
            road_skim = room.cash("Chairman") - chair_before
            assert road_skim > 0 and room.cash("Builder") == builder_before + road_adv - road_skim
            # Builder audits Road Grant (>25% skim) -> recovers 100% of road grant + Chairman gets 45s Warrant!
            room.action("Builder", "ROAD_AUDIT_GRANT", delta=2)
            assert room.live["road_audit_status"] == "BUSTED"
            assert room.cash("Builder") == builder_before + road_adv
            assert room.seats["Chairman"]["warrant"] > room.time
        spots = room.live["pickups"]
        assert len(spots) == 2 and spots[0] != spots[1]
        assert all(p not in previous for p in spots)
        assert math.dist(spots[0], LOCATIONS["sites"][step]) < math.dist(spots[1], LOCATIONS["sites"][step])
        if step < 5:
            assert all(p in LOCATIONS["north"] for p in spots)
        previous = spots
        before = room.cash("Builder")
        choice = step % 2
        room.action("Builder", ("TAKE_STEEL", "TAKE_BAMBOO")[choice], spots[choice], delta=3)
        if not choice:
            room.action("Reporter", "REPORTER_PHOTO_BUST", target="Builder", route="arrest")
            assert room.live["events"][-1]["kind"] == "PHOTO_MISS"
            assert room.seats["Builder"]["item"] == "steel" and room.cash("Reporter") == 2000
        kind = "BRIDGE_SEGMENT" if step < 5 else "ROAD_REPAIR"
        room.action("Builder", kind, LOCATIONS["sites"][step])
        assert room.cash("Builder") == before + (1500, 4500)[choice]
        assert room.live["completed"] == step + 1
    assert not room.live["pickups"]
    print("PASS 5 bridge spans -> Stage 2 Road Grant & Audit -> 6 full road segments, rotating supplies and ferry")


def test_slider_and_audit():
    # Case 1: Greedy skim (55% cap, even if client sends 95%!) -> Builder audits -> BUSTED & Builder gets 100%!
    room = Room()
    advance = room.live["grant_advance"]
    room.action("Chairman", "SKIM_GRANT", amount=95)
    assert room.cash("Builder") >= int(advance * 0.45)
    assert room.cash("Chairman") == advance - room.cash("Builder")
    room.action("Builder", "AUDIT_GRANT", delta=3)
    assert room.live["audit_status"] == "BUSTED"
    assert room.cash("Builder") == advance and room.cash("Chairman") == 0
    assert room.seats["Chairman"]["warrant"] > room.time

    # Case 2: Safe skim (20% <= 25%) -> Builder audits -> FALSE REPORT (-1,500 fine), Chairman keeps skim!
    room2 = Room()
    adv2 = room2.live["grant_advance"]
    room2.action("Chairman", "SKIM_GRANT", amount=20)
    skim2 = room2.cash("Chairman")
    sent2 = room2.cash("Builder")
    assert skim2 > 0 and sent2 == adv2 - skim2
    room2.action("Builder", "AUDIT_GRANT", delta=3)
    assert room2.live["audit_status"] == "CLEARED"
    assert room2.cash("Chairman") == skim2
    assert room2.cash("Builder") == sent2 - 1500
    print("PASS 0-55% skim slider hard floor (45%) + Builder audit bust & false-report fine")


def test_all_player_phone_snitch():
    room = Room()
    room.action("Chairman", "FAIR_BUDGET")
    room.action("Builder", "ACCEPT_GRANT")
    room.action("Builder", "TAKE_BAMBOO", room.live["pickups"][1])
    # Wholesaler out of 15m range -> rejected
    room.action("Wholesaler", "PLAYER_SNITCH_BUST", target="Builder", route="snitch", distance=15.01, ok=False)
    # Wholesaler snaps Builder holding Bamboo within 15m -> 45s Police Warrant + +1,000 BDT + 45s cooldown!
    before_w = room.cash("Wholesaler")
    room.action("Wholesaler", "PLAYER_SNITCH_BUST", target="Builder", route="snitch", distance=12.0)
    assert room.cash("Wholesaler") == before_w + 1000
    assert room.seats["Builder"]["warrant"] == room.time + 45
    assert room.seats["Builder"]["item"] == "bamboo"
    # Immediate second snitch blocked by 45s cooldown
    room.action("Wholesaler", "PLAYER_SNITCH_BUST", target="Builder", route="snitch", distance=10.0, ok=False)
    # Police arrests snitched Builder legally on the 45s warrant!
    room.action("Police", "POLICE_TASER_ARREST", target="Builder", route="arrest", distance=9.0)
    assert room.seats["Builder"]["jail"] > room.time
    # Chairman false snitch on innocent Reporter -> SNITCH_MISS (+8 Heat, 15s cooldown)
    room.action("Chairman", "PLAYER_SNITCH_BUST", target="Reporter", route="snitch", distance=8.0)
    assert room.live["events"][-1]["kind"] == "SNITCH_MISS"
    assert room.seats["Chairman"]["heat"] >= 8.0
    print("PASS all-player 15m Phone Snitch -> 45s Police Warrant, cooldown & false-snitch guard")


def test_chairman_55s_and_multi_report_stagger():
    room = Room()
    a = room.action
    a("Chairman", "SKIM_GRANT", amount=20)
    a("Builder", "ACCEPT_GRANT")
    # Report #1: Builder caught with bamboo -> immediate 45s warrant
    a("Builder", "TAKE_BAMBOO", room.live["pickups"][1])
    a("Reporter", "REPORTER_PHOTO_BUST", target="Builder", route="arrest")
    b_t = room.time
    assert room.seats["Builder"]["warrant_notify_at"] == b_t
    assert room.seats["Builder"]["warrant"] == b_t + 45.0
    assert room.seats["Builder"]["warrant_total"] == 45.0
    # Report #2 while Police is ALREADY busy on Builder: Chairman caught with voucher -> +5s delay & 55s Chairman run!
    a("Chairman", "STAMP_VOUCHER", "desk", delta=2.0)
    a("Reporter", "REPORTER_PHOTO_BUST", target="Chairman", route="arrest", delta=1.0)
    c_t = room.time
    assert abs(room.seats["Chairman"]["warrant_notify_at"] - (c_t + 5.0)) < 0.01
    assert abs(room.seats["Chairman"]["warrant"] - (c_t + 5.0 + 55.0)) < 0.01
    assert room.seats["Chairman"]["warrant_total"] == 55.0
    # Advance 5.5s -> BOTH reports now active simultaneously!
    room.refresh(5.5)
    assert room.seats["Builder"]["warrant"] > room.time and room.seats["Chairman"]["warrant"] > room.time
    # Police arrests Builder first -> Chairman's warrant stays LIVE so Police works both reports!
    a("Police", "POLICE_TASER_ARREST", target="Builder", route="arrest", distance=8.0)
    assert room.seats["Builder"]["jail"] > room.time and room.seats["Chairman"]["warrant"] > room.time
    assert room.live["crisis_active"]
    # Police arrests Chairman -> heaviest punishment: 60% cash seized & 35s first-strike jail!
    chair_before = room.cash("Chairman")
    a("Police", "POLICE_TASER_ARREST", target="Chairman", route="arrest", delta=3.0, distance=8.0)
    assert room.cash("Chairman") == chair_before - round(chair_before * 0.60)
    assert abs(room.seats["Chairman"]["jail"] - (room.time + 1.2 + 35.0)) < 0.05
    assert not room.live["crisis_active"]
    print("PASS 55s Chairman warrant, heaviest 60%/35s punishment & +5s multi-report stagger")


def test_pending_warrant_queue_while_police_jailed():
    # Case A: Police caught taking chanda -> jailed 20s -> Chairman snitched while Police is locked up
    #         -> Chairman's 55s warrant stays QUEUED (not lost!) and starts at full 55s when Police exits jail!
    room = Room()
    a = room.action
    a("Chairman", "FAIR_BUDGET")
    a("Builder", "ACCEPT_GRANT")
    if room.live["chanda_stall"] < 0:
        room.refresh(room.live["chanda_wait"] + 1.0)
    st_idx = room.live["chanda_stall"]
    a("Police", "CHANDA_START", LOCATIONS["stalls"][st_idx])
    a("Builder", "PLAYER_SNITCH_BUST", target="Police", route="snitch", distance=8.0, delta=1.0)
    pol_release = room.seats["Police"]["jail"]
    assert abs((pol_release - room.time) - 21.2) < 0.05
    # 4s later (Police still in B22B Jail!), Chairman stamps voucher and gets snapped by Reporter!
    a("Chairman", "STAMP_VOUCHER", "desk", delta=4.0)
    a("Reporter", "REPORTER_PHOTO_BUST", target="Chairman", route="arrest", distance=8.0)
    assert room.seats["Chairman"]["jail"] == 0.0
    assert abs(room.seats["Chairman"]["warrant_notify_at"] - pol_release) < 0.05
    assert abs(room.seats["Chairman"]["warrant"] - (pol_release + 55.0)) < 0.05
    # Advance right to Police release -> Chairman's full 55.0s warrant activates immediately!
    room.refresh((pol_release - room.time) + 0.1)
    assert room.seats["Police"]["jail"] == 0.0
    assert room.seats["Chairman"]["warrant"] > room.time + 54.0 and room.live["crisis_active"]
    # Police can now arrest Chairman cleanly on that queued warrant!
    a("Police", "POLICE_TASER_ARREST", target="Chairman", route="arrest", distance=8.0)
    assert room.seats["Chairman"]["jail"] > room.time

    # Case B: Police ALREADY has an active warrant on Builder, then false-tases Reporter -> jailed!
    #         Builder's remaining warrant time is frozen & re-queued until Police exits jail!
    room.refresh(5.0)
    a("Builder", "TAKE_BAMBOO", room.live["pickups"][1])
    a("Reporter", "REPORTER_PHOTO_BUST", target="Builder", route="arrest", distance=8.0)
    room.refresh(10.0)
    # Builder had ~35s left -> Police false-tases innocent Reporter -> Police jailed for 26.2s!
    a("Police", "POLICE_TASER_ARREST", target="Reporter", route="arrest", distance=6.0)
    pol_rel2 = room.seats["Police"]["jail"]
    assert pol_rel2 > room.time
    assert abs(room.seats["Builder"]["warrant_notify_at"] - pol_rel2) < 0.05
    assert room.seats["Builder"]["warrant"] >= pol_rel2 + 34.0
    print("PASS Pending Warrant Queue (both queued while Police jailed & frozen on Police misconduct)")


def test_heat_100_most_wanted_bounty():
    # 1. Non-Police (Wholesaler) hits 100 Heat -> automatic 45s Most Wanted Police Bounty (no photo needed!)
    #    Surviving the full 45s chase cools Heat by -30 (down to 70)!
    room = Room()
    a = room.action
    a("Chairman", "FAIR_BUDGET")
    a("Builder", "ACCEPT_GRANT")
    # Trigger 4 customer-caught events (+25 heat each -> 100 Heat!)
    for _ in range(4):
        room.at_turn(1.5)
        a("Wholesaler", "MAGNET_ON", "scale")
    assert room.seats["Wholesaler"]["heat"] == 100.0
    assert room.seats["Wholesaler"]["heat_bounty"]
    assert abs(room.seats["Wholesaler"]["warrant"] - (room.time + 45.0)) < 0.05
    # Survive 46s -> warrant expires & Heat cools -30 (to 70.0)!
    room.refresh(46.0)
    assert room.seats["Wholesaler"]["warrant"] == 0.0
    assert not room.seats["Wholesaler"]["heat_bounty"]
    assert room.seats["Wholesaler"]["heat"] == 70.0

    # 2. Push back to 100 Heat (2 more catches: 70 -> 95 -> 100) -> Bounty re-triggers -> Police arrests & cools -40 (to 60)!
    for _ in range(2):
        room.at_turn(1.5)
        a("Wholesaler", "MAGNET_ON", "scale")
    assert room.seats["Wholesaler"]["heat"] == 100.0 and room.seats["Wholesaler"]["warrant"] > room.time
    a("Police", "POLICE_TASER_ARREST", target="Wholesaler", route="arrest", distance=8.0)
    assert room.seats["Wholesaler"]["jail"] > room.time
    assert room.seats["Wholesaler"]["heat"] == 60.0 and not room.seats["Wholesaler"]["heat_bounty"]

    # 3. Police hits 100 Heat -> ACC (DuDok) sends Police straight to B22B Jail (20s) + -1,500 BDT + cools to 50 Heat!
    room.seats["Police"]["heat"] = 85.0
    # Push Police +20 via misconduct -> actually use clean room2 with real chanda/bribe/false-tase events!
    room2 = Room()
    a2 = room2.action
    a2("Chairman", "FAIR_BUDGET")
    a2("Builder", "ACCEPT_GRANT")
    # Build Police heat legitimately to 100: 4x false-tase misconduct (+20 each = 80) + 1x Reporter chanda bust (+35 -> 100)!
    for _ in range(4):
        a2("Police", "POLICE_TASER_ARREST", target="Reporter", route="arrest", distance=6.0)
        room2.refresh(30.0)
    assert room2.seats["Police"]["heat"] == 80.0
    # One more misconduct (+20 -> 100) triggers HEAT_ACC_JAIL or next chanda (+14 -> 94) + misconduct (+20 -> 100)!
    # Let's take 1 clean chanda (+14 -> 94), wait cooldown, take 1 more clean chanda (+14 -> 100 -> HEAT_ACC_JAIL)!
    for _ in range(2):
        if room2.live["chanda_stall"] < 0:
            room2.refresh(room2.live["chanda_wait"] + 1.0)
        sidx = room2.live["chanda_stall"]
        a2("Police", "CHANDA_START", LOCATIONS["stalls"][sidx])
        a2("Police", "CHANDA", LOCATIONS["stalls"][sidx], delta=3.6)
    assert room2.seats["Police"]["jail"] > room2.time
    assert room2.seats["Police"]["heat"] == 50.0
    assert any(e["kind"] == "HEAT_ACC_JAIL" for e in room2.live["events"])
    print("PASS Heat=100 Most Wanted Bounty (45s chase, -30 survive/-40 arrest cooldown & Police ACC Jail)")


if __name__ == "__main__":
    if os.getenv("VILLAGE_TEST_DATABASE") != "yes":
        raise SystemExit("Point MYSQL_* at a disposable database and set VILLAGE_TEST_DATABASE=yes")
    test_roles()
    test_construction()
    test_slider_and_audit()
    test_all_player_phone_snitch()
    test_chairman_55s_and_multi_report_stagger()
    test_pending_warrant_queue_while_police_jailed()
    test_heat_100_most_wanted_bounty()
