# =============================================================================
# File: backend/village_match_rules.py
# Purpose: Game rules for a live 12-minute 5-player village match.
#          Replays saved actions from ACTS to restore hands, construction,
#          warrants, heat bounties, and jail timers accurately.
#          Written with plain beginner Python (zero lambda, zero comprehensions).
# =============================================================================

import json
import math
import os
import random

# Load village landmark 3D coordinates from godot_client/data/village_match_locations.json
MAP_FILE = os.path.join(
    os.path.dirname(os.path.abspath(__file__)),
    "..",
    "godot_client",
    "data",
    "village_match_locations.json",
)
with open(MAP_FILE, "r", encoding="utf-8") as map_file:
    LOCATIONS = json.load(map_file)

# Match & role timing constants (in seconds)
MATCH_SECONDS = 720
GRANT_SECONDS = 15.0
AUDIT_SECONDS = 20.0
MAX_SKIM_PCT = 55
SAFE_SKIM_PCT = 25
WARRANT_SECONDS = 45
CHAIRMAN_WARRANT_SECONDS = 55
POLICE_CHANDA_JAIL_SECONDS = 20.0
REPORT_STAGGER_SECONDS = 5.0
SNITCH_RANGE = 15.0
SNITCH_COOLDOWN = 45.0
CHANDA_HOLD_SECONDS = 3.5
CHANDA_FIRST_MIN = 12.0
CHANDA_FIRST_MAX = 18.0
CHANDA_WAIT_MIN = 30.0
CHANDA_WAIT_MAX = 40.0
CHANDA_OPEN_SECONDS = 32.0
RELIEF_HOLD_SECONDS = 4.0
ESCAPE_SECONDS = 5.0

CONTRABAND = {"bamboo", "magnet", "voucher", "cash"}
MATERIALS = {"TAKE_STEEL": "steel", "TAKE_BAMBOO": "bamboo", "CREDIT_STEEL": "credit"}
ROLES = {
    "Politician": "Chairman",
    "Construction": "Builder",
    "Wholesaler": "Wholesaler",
    "News": "Reporter",
    "Police": "Police",
}


# Simple exception raised when a player's move breaks a game rule
class Refused(ValueError):
    pass


def require(condition, message="That action is unavailable."):
    if not condition:
        raise Refused(message)


# Check that a 3D [x, y, z] position sent by Godot is inside the playable village
def point(value):
    require(isinstance(value, list) and len(value) == 3)
    for number in value:
        require(type(number) in (float, int) and math.isfinite(number))
    require(abs(value[0]) <= 190 and -5 <= value[1] <= 25 and abs(value[2]) <= 115)
    return value


def nearby(position, destination, radius=2.45):
    require(math.dist(position, destination) <= radius, "Move closer.")


# Clear whatever item a player is carrying
def clear_player_hand(player):
    player["item"] = ""
    player["expires"] = 0.0
    player["chanda_start"] = 0.0
    player["chanda_stall"] = -1
    player["relief_start"] = 0.0


# Chairman gets a longer 55s Police chase warrant; everyone else gets 45s
def get_warrant_duration(player):
    if player["role"] == "Chairman":
        return CHAIRMAN_WARRANT_SECONDS
    return WARRANT_SECONDS


# Helper sorting functions (plain named functions instead of lambda!)
def sort_by_warrant_time(player):
    return (player["warrant_notify_at"], player["user_id"])


def sort_by_final_score(player):
    return (-player["final_score"], player["user_id"])


def customer_window(elapsed):
    turn = int(elapsed // 10)
    durations = (2.8, 3.6, 3.1, 3.9)
    return turn, elapsed % 10, durations[turn % 4]


# Pick deterministic Steel (nearby) and Bamboo (farther away) pickup spots for each build segment
def supplies(match_id, completed):
    rng = random.Random(7919 * match_id)
    previous = []

    for step in range(completed + 1):
        candidates = list(LOCATIONS["north"])
        if step >= 5:
            candidates.extend(LOCATIONS["south"])

        available = []
        for spot in candidates:
            if spot not in previous:
                available.append(spot)

        site_index = min(step, len(LOCATIONS["sites"]) - 1)
        site = LOCATIONS["sites"][site_index]

        # Sort available spots from closest to farthest from the build site
        pairs = []
        for spot in available:
            pairs.append((math.dist(spot, site), spot))
        pairs.sort()

        ordered = []
        for pair in pairs:
            ordered.append(pair[1])

        # Steel (legit rods) always spawns near the active build site
        near_count = min(3, len(ordered))
        near_pool = ordered[:near_count]
        steel = rng.choice(near_pool)

        # Bamboo (cheap contraband) spawns farther away for real travel risk
        far_pool = []
        if len(ordered) <= 12:
            slice_spots = ordered[5:]
        else:
            slice_spots = ordered[6:14]

        for spot in slice_spots:
            if spot != steel:
                far_pool.append(spot)

        if len(far_pool) == 0:
            for spot in ordered[near_count:]:
                if spot != steel:
                    far_pool.append(spot)
        if len(far_pool) == 0:
            for spot in ordered:
                if spot != steel:
                    far_pool.append(spot)

        bamboo = rng.choice(far_pool)
        previous = [steel, bamboo]

    return previous


class VillageRound:
    """Tracks one live 5-player village match by replaying saved ACTS rows."""

    def __init__(self, cycle, players, history, now):
        self.cycle = cycle
        self.now = now
        self.seats = {}
        self.roles = {}
        self.events = []
        self.pending = []
        self.ready = set()
        self.first_ready = 0.0
        self.start = 0.0
        self.grant = ""
        self.grant_sent = 0
        self.grant_skim = 0
        self.grant_skim_pct = 0
        self.audit_deadline = 0.0
        self.audit_status = ""
        self.road_grant_start = 0.0
        self.road_grant = ""
        self.road_grant_sent = 0
        self.road_grant_skim = 0
        self.road_grant_skim_pct = 0
        self.road_audit_deadline = 0.0
        self.road_audit_status = ""
        self.completed = 0
        self.built_at = 0.0
        self.customer_done = -1
        self.rigged = False
        self.magnet_deadline = 0.0
        self.chanda_base_at = 0.0
        self.chanda_seq = 0
        self.chanda_last_stall = -1
        self.is_demo_match = False
        self._crisis_spans = []
        self.vault = {}

        for player in players:
            uid = int(player["user_id"])
            first_word = player["role_name"].split()[0]
            role = ROLES[first_word]
            self.roles[role] = uid
            self.seats[uid] = player
            self.vault[player["team_no"]] = int(player["vault_cash"])

            player["role"] = role
            player["item"] = ""
            player["expires"] = 0.0
            player["cooldown"] = 0.0
            player["offense"] = 0
            player["zone"] = ""
            player["warrant"] = 0.0
            player["warrant_notify_at"] = 0.0
            player["warrant_total"] = 0.0
            player["heat_bounty"] = False
            player["jail"] = 0.0
            player["slot"] = 0
            player["offer"] = 0
            player["unlocked"] = False
            player["ko"] = False
            player["escape"] = 0.0
            player["hits"] = 0
            player["fire"] = 0.0
            player["snitch_cd"] = 0.0
            player["chanda_start"] = 0.0
            player["chanda_stall"] = -1
            player["relief_start"] = 0.0
            player["stun"] = 0.0
            player["warnings"] = 0
            player["marks"] = 0.0
            player["deposited"] = 0
            player["heat"] = float(player["heat"])
            player["expose_meter"] = float(player["expose_meter"])

        for event in history:
            self.observe(event)

        for player in self.seats.values():
            self.expire(player, now)

    def grant_advance(self, stage=1):
        raw = int(self.cycle.get("opening_budget", 46000))
        if stage == 2:
            rng = random.Random(31337 * int(self.cycle["match_id"]) + raw)
            return rng.randrange(8000, 14500, 500)
        scaled = 8000.0 + ((raw - 36000.0) / 20000.0) * 6000.0
        rounded = int(round(scaled / 500.0)) * 500
        return max(8000, min(14000, rounded))

    def _issue_warrant(self, target, at, zone):
        duration = get_warrant_duration(target)
        police = self.seats.get(self.roles.get("Police"))

        base_start = at
        if police is not None and police["jail"] > at:
            base_start = police["jail"]

        already_busy = False
        for p in self.seats.values():
            if p["role"] != "Police" and p is not target and p["warrant"] > base_start:
                already_busy = True
                break

        notify_at = base_start + REPORT_STAGGER_SECONDS if already_busy else base_start
        target["warrant"] = notify_at + duration
        target["warrant_notify_at"] = notify_at
        target["warrant_total"] = float(duration)
        target["zone"] = zone
        self._begin_crisis_span(notify_at, notify_at + duration)

    def active_crisis(self, at=None):
        t = self.now if at is None else at
        for p in self.seats.values():
            has_warrant = (p["role"] != "Police" and p["warrant"] > t and t >= p["warrant_notify_at"])
            if has_warrant or p["escape"] > t:
                return True
        return False

    def _begin_crisis_span(self, start_t, end_t):
        self._crisis_spans.append([start_t, end_t])
        police = self.seats.get(self.roles.get("Police"))
        if police is not None and police["item"] == "cash":
            clear_player_hand(police)

    def _clamp_crisis_spans_if_clear(self, at):
        if self.active_crisis(at):
            return
        for span in self._crisis_spans:
            if span[0] <= at < span[1]:
                span[1] = at

    def _effective_chanda_elapsed(self, at):
        if at <= self.chanda_base_at:
            return 0.0

        clipped = []
        for span in self._crisis_spans:
            cs = max(self.chanda_base_at, span[0])
            ce = min(at, span[1])
            if ce > cs:
                clipped.append((cs, ce))

        if len(clipped) == 0:
            return at - self.chanda_base_at

        clipped.sort()
        paused = 0.0
        cur_s = clipped[0][0]
        cur_e = clipped[0][1]
        for pair in clipped[1:]:
            if pair[0] <= cur_e:
                cur_e = max(cur_e, pair[1])
            else:
                paused = paused + (cur_e - cur_s)
                cur_s = pair[0]
                cur_e = pair[1]
        paused = paused + (cur_e - cur_s)
        return max(0.0, (at - self.chanda_base_at) - paused)

    def chanda_schedule(self, at=None):
        t = self.now if at is None else at
        if not self.start:
            return -1, 0.0, False, 0.0
        if self.active_crisis(t):
            return -1, 0.0, True, 0.0

        police = self.seats[self.roles["Police"]]
        if police["jail"] > t or police["ko"]:
            return -1, 0.0, False, 0.0
        if police["item"] == "cash" and police["chanda_start"] > 0.0 and police["chanda_stall"] >= 0:
            left = max(0.1, CHANDA_HOLD_SECONDS - (t - police["chanda_start"]))
            return int(police["chanda_stall"]), 0.0, False, left

        elapsed = self._effective_chanda_elapsed(t)
        rng = random.Random(104729 * int(self.cycle["match_id"]) + 997 * self.chanda_seq)
        stall_count = len(LOCATIONS["stalls"])
        prev_stall = self.chanda_last_stall
        cursor = 0.0

        for slot_k in range(64):
            if self.chanda_seq == 0 and slot_k == 0:
                wait_dur = rng.uniform(CHANDA_FIRST_MIN, CHANDA_FIRST_MAX)
            else:
                wait_dur = rng.uniform(CHANDA_WAIT_MIN, CHANDA_WAIT_MAX)

            candidates = []
            for idx in range(stall_count):
                if idx != prev_stall:
                    candidates.append(idx)
            if len(candidates) == 0:
                candidates = list(range(stall_count))

            stall_idx = rng.choice(candidates)
            prev_stall = stall_idx

            if elapsed < cursor + wait_dur:
                return -1, (cursor + wait_dur) - elapsed, False, 0.0
            cursor = cursor + wait_dur
            if elapsed < cursor + CHANDA_OPEN_SECONDS:
                return stall_idx, 0.0, False, (cursor + CHANDA_OPEN_SECONDS) - elapsed
            cursor = cursor + CHANDA_OPEN_SECONDS

        return -1, CHANDA_WAIT_MIN, False, 0.0

    def expire(self, player, at):
        if player["expires"] and at >= player["expires"]:
            clear_player_hand(player)
        if player["escape"] and at >= player["escape"]:
            player["jail"] = 0.0
            player["escape"] = 0.0
            player["unlocked"] = False
        if player["jail"] and not player["escape"] and at >= player["jail"]:
            player["jail"] = 0.0
            player["offer"] = 0
            player["unlocked"] = False
            player["ko"] = False
        if player["warrant"] <= at:
            player["warrant"] = 0.0
            player["warrant_notify_at"] = 0.0
            player["warrant_total"] = 0.0

    def observe(self, event):
        kind = event["kind"]
        actor = self.seats[event["actor"]]
        target = self.seats[event["target"]]
        at = event["at"]
        amount = event["amount"]
        self.expire(actor, at)
        self.expire(target, at)
        self.events.append(event)

        if kind == "VILLAGE_READY":
            self.ready.add(actor["user_id"])
            if not self.first_ready:
                self.first_ready = at
        elif kind == "VILLAGE_START":
            self.start = at
            self.chanda_base_at = at
        elif kind in ("FAIR_BUDGET", "SKIM_GRANT"):
            self.grant = kind
            advance = self.grant_advance(1)
            self.grant_sent = min(advance, max(0, amount))
            self.grant_skim = max(0, advance - self.grant_sent)
            if advance > 0:
                self.grant_skim_pct = int(round((100.0 * self.grant_skim) / float(advance)))
            else:
                self.grant_skim_pct = 0
            self.audit_deadline = at + AUDIT_SECONDS
        elif kind == "ACCEPT_GRANT":
            self.audit_status = "ACCEPTED"
        elif kind == "GRANT_AUDIT_BUST":
            self.audit_status = "BUSTED"
            actor["marks"] = actor["marks"] + 5.0
            self._issue_warrant(target, at, "B01 Parishad Plaza")
        elif kind == "GRANT_AUDIT_MISS":
            self.audit_status = "CLEARED"
        elif kind in ("ROAD_FAIR_BUDGET", "ROAD_SKIM_GRANT"):
            self.road_grant = kind
            advance = self.grant_advance(2)
            self.road_grant_sent = min(advance, max(0, amount))
            self.road_grant_skim = max(0, advance - self.road_grant_sent)
            if advance > 0:
                self.road_grant_skim_pct = int(round((100.0 * self.road_grant_skim) / float(advance)))
            else:
                self.road_grant_skim_pct = 0
            self.road_audit_deadline = at + AUDIT_SECONDS
        elif kind == "ROAD_ACCEPT_GRANT":
            self.road_audit_status = "ACCEPTED"
        elif kind == "ROAD_AUDIT_BUST":
            self.road_audit_status = "BUSTED"
            actor["marks"] = actor["marks"] + 5.0
            self._issue_warrant(target, at, "B01 Parishad Plaza")
        elif kind == "ROAD_AUDIT_MISS":
            self.road_audit_status = "CLEARED"
        elif kind in MATERIALS:
            actor["item"] = MATERIALS[kind]
        elif kind in ("BRIDGE_SEGMENT", "ROAD_REPAIR"):
            self.completed = self.completed + 1
            self.built_at = at
            if self.completed == 5 and not self.road_grant_start:
                self.road_grant_start = at
            used_item = actor["item"]
            clear_player_hand(actor)
            if used_item == "bamboo":
                actor["marks"] = actor["marks"] + 5.5
            elif used_item == "credit":
                actor["marks"] = actor["marks"] + 2.0
            else:
                actor["marks"] = actor["marks"] + 2.5
        elif kind == "STAMP_VOUCHER":
            actor["item"] = "voucher"
            actor["relief_start"] = 0.0
            actor["cooldown"] = at + 45
        elif kind == "RELIEF_CASH_START":
            actor["relief_start"] = at
        elif kind == "RELIEF_CASH_CANCEL":
            actor["relief_start"] = 0.0
        elif kind == "FAKE_RELIEF_VOUCHER":
            clear_player_hand(actor)
            actor["cooldown"] = at + 45
            actor["marks"] = actor["marks"] + 3.5
        elif kind == "CHANDA_START":
            actor["item"] = "cash"
            actor["chanda_start"] = at
            actor["chanda_stall"] = int(amount)
            actor["expires"] = at + 6.0
        elif kind == "DEMO_CHANDA_LOOP":
            self.is_demo_match = True
            actor["item"] = "cash"
            actor["chanda_start"] = at
            actor["chanda_stall"] = int(amount)
            actor["expires"] = at + 24.0
        elif kind == "DEMO_RELIEF_LOOP":
            self.is_demo_match = True
            actor["item"] = "voucher"
            actor["relief_start"] = at
            actor["expires"] = at + 24.0
        elif kind == "CHANDA_CANCEL":
            clear_player_hand(actor)
        elif kind == "CHANDA":
            last_idx = int(actor.get("chanda_stall", -1))
            if last_idx >= 0:
                self.chanda_last_stall = last_idx
            self.chanda_base_at = at
            self.chanda_seq = self.chanda_seq + 1
            clear_player_hand(actor)
            actor["cooldown"] = at + CHANDA_WAIT_MIN
            actor["marks"] = actor["marks"] + 1.0
        elif kind == "MAGNET_ON":
            actor["item"] = "magnet"
            self.magnet_deadline = at + amount / 1000.0
            self.rigged = False
        elif kind == "LOCK_WEIGHT":
            self.rigged = True
        elif kind in ("DROP_ITEM", "HONEST_WEIGH", "MAGNET_SCAM", "CUSTOMER_CAUGHT"):
            if kind != "DROP_ITEM":
                self.customer_done = int((at - self.start) // 10)
                if kind == "MAGNET_SCAM":
                    actor["marks"] = actor["marks"] + 2.5
                    actor["cooldown"] = at + 18
            if actor["item"] == "magnet":
                self.rigged = False
            clear_player_hand(actor)
        elif kind == "PHOTO_MISS":
            actor["fire"] = at + 2.0
        elif kind == "SNITCH_MISS":
            actor["snitch_cd"] = at + 15.0
        elif kind == "PLAYER_SNITCH_BUST":
            event["item"] = target["item"]
            cd = 4.0 if self.is_demo_match else SNITCH_COOLDOWN
            actor["snitch_cd"] = at + cd
            if target["role"] == "Police":
                last_idx = int(target.get("chanda_stall", -1))
                if last_idx >= 0:
                    self.chanda_last_stall = last_idx
                self.chanda_base_at = at
                self.chanda_seq = self.chanda_seq + 1
                self.imprison(target, at, at + 1.2 + POLICE_CHANDA_JAIL_SECONDS)
                actor["marks"] = actor["marks"] + 8.0
            else:
                target["relief_start"] = 0.0
                actor["marks"] = actor["marks"] + 5.0
                self._issue_warrant(target, at, event.get("zone", "Village"))
        elif kind == "REPORTER_PHOTO_BUST":
            event["item"] = target["item"]
            if target["item"] == "magnet":
                target["cooldown"] = at + 15
                self.customer_done = int((at - self.start) // 10)
                self.rigged = False
            if target["role"] == "Police":
                last_idx = int(target.get("chanda_stall", -1))
                if last_idx >= 0:
                    self.chanda_last_stall = last_idx
                self.chanda_base_at = at
                self.chanda_seq = self.chanda_seq + 1
                self.imprison(target, at, at + 1.2 + POLICE_CHANDA_JAIL_SECONDS)
                actor["fire"] = at + 0.45
                actor["marks"] = actor["marks"] + 30.0
            else:
                clear_player_hand(target)
                actor["fire"] = at + 0.45
                actor["marks"] = actor["marks"] + 30.0
                self._issue_warrant(target, at, event.get("zone", "Village"))
        elif kind in ("TASER_MISS", "TASE_VILLAGER", "FALSE_TASE", "POLICE_TASER_ARREST"):
            actor["fire"] = at + 2.5
            if kind == "TASE_VILLAGER":
                actor["warnings"] = actor["warnings"] + 1
            elif kind == "FALSE_TASE":
                target["stun"] = at + 3
            elif kind == "POLICE_TASER_ARREST":
                actor["marks"] = actor["marks"] + 30.0
                target["offense"] = target["offense"] + 1
                offense_idx = min(target["offense"], 3) - 1
                if target["role"] == "Chairman":
                    duration = (35, 50, 65)[offense_idx]
                else:
                    duration = (25, 40, 55)[offense_idx]
                self.imprison(target, at, at + 1.2 + duration)
                self._clamp_crisis_spans_if_clear(at)
        elif kind == "MISCONDUCT":
            actor["marks"] = actor["marks"] - 20.0
            actor["warnings"] = 0
            self.imprison(actor, at, at + 26.2)
        elif kind == "HEAT_MAX_BOUNTY":
            actor["heat_bounty"] = True
            self._issue_warrant(actor, at, event.get("zone", "Most Wanted (100 Heat)"))
        elif kind == "HEAT_BOUNTY_ESCAPED":
            actor["heat_bounty"] = False
        elif kind == "HEAT_ACC_JAIL":
            last_idx = int(actor.get("chanda_stall", -1))
            if last_idx >= 0:
                self.chanda_last_stall = last_idx
            self.chanda_base_at = at
            self.chanda_seq = self.chanda_seq + 1
            actor["marks"] = actor["marks"] - 15.0
            self.imprison(actor, at, at + 1.2 + POLICE_CHANDA_JAIL_SECONDS)
        elif kind == "OFFER_BRIBE":
            actor["offer"] = amount
        elif kind == "JAIL_BRIBE":
            actor["offer"] = 0
            actor["unlocked"] = True
        elif kind == "CELL_EXIT":
            actor["escape"] = at + ESCAPE_SECONDS
            actor["unlocked"] = False
            actor["hits"] = 0
            self.seats[self.roles["Police"]]["fire"] = at
            self._begin_crisis_span(at, at + ESCAPE_SECONDS)
        elif kind in ("PISTOL_HIT", "PISTOL_MISS", "POLICE_SHOOT_ARREST"):
            actor["fire"] = at + 0.36
            if kind == "PISTOL_HIT":
                target["hits"] = target["hits"] + 1
            if kind == "POLICE_SHOOT_ARREST":
                actor["marks"] = actor["marks"] + 20.0
                self.imprison(target, at, target["jail"] + 10.0, True)
                self._clamp_crisis_spans_if_clear(at)
        elif kind == "VAULT_LAUNDER":
            actor["deposited"] = actor["deposited"] + amount

    def imprison(self, player, at, deadline, ko=False):
        occupied = []
        for p in self.seats.values():
            if p["jail"] > at and p is not player and not p["escape"]:
                occupied.append(p["slot"])

        slot = 0
        for candidate in range(4):
            if candidate not in occupied:
                slot = candidate
                break

        if player["item"] == "magnet":
            self.rigged = False
        clear_player_hand(player)

        player["jail"] = deadline
        player["slot"] = slot
        player["ko"] = ko
        player["stun"] = at + 2.5
        player["warrant"] = 0.0
        player["warrant_notify_at"] = 0.0
        player["warrant_total"] = 0.0
        player["heat_bounty"] = False
        player["offer"] = 0
        player["unlocked"] = False
        player["escape"] = 0.0
        player["hits"] = 0

        # If Police gets jailed, pause/queue any active warrants until Police exits jail
        if player["role"] == "Police":
            if player["heat"] >= 100.0:
                player["heat"] = 60.0
            queued_offset = 0.0
            ordered_others = sorted(self.seats.values(), key=sort_by_warrant_time)
            for other in ordered_others:
                if other is player or other["warrant"] <= at:
                    continue
                if other["warrant_notify_at"] < at:
                    remaining = max(10.0, other["warrant"] - at)
                else:
                    remaining = max(10.0, other["warrant"] - other["warrant_notify_at"])
                new_notify = deadline + queued_offset
                other["warrant_notify_at"] = new_notify
                other["warrant"] = new_notify + remaining
                other["warrant_total"] = remaining
                self._begin_crisis_span(new_notify, new_notify + remaining)
                queued_offset = queued_offset + REPORT_STAGGER_SECONDS
            self._clamp_crisis_spans_if_clear(at)

    def _check_heat_bounty(self, player):
        if player["heat"] < 100.0 or player["jail"] > self.now:
            return
        if player["role"] == "Police":
            fine = min(1500, player["pocket_cash"])
            player["pocket_cash"] = player["pocket_cash"] - fine
            self.record(player, "HEAT_ACC_JAIL", fine, heat=-50)
        elif player["warrant"] <= self.now:
            self.record(player, "HEAT_MAX_BOUNTY", zone="Most Wanted (100 Heat)")

    def record(self, actor, kind, amount=0, target=None, heat=0, zone=None, npc=None):
        if target is None:
            target = actor
        actor_before = actor["heat"]
        actor["heat"] = min(100.0, max(0.0, actor["heat"] + heat))

        event = {
            "actor": actor["user_id"],
            "target": target["user_id"],
            "kind": kind,
            "at": self.now,
            "amount": amount,
            "heat": heat,
        }
        if zone is not None:
            event["zone"] = zone
        if npc is not None:
            event["npc"] = npc

        self.pending.append(event)
        self.observe(event)

        if kind not in ("HEAT_MAX_BOUNTY", "HEAT_ACC_JAIL", "HEAT_BOUNTY_ESCAPED"):
            if heat > 0 or (actor["heat"] >= 100.0 and actor["heat"] > actor_before):
                self._check_heat_bounty(actor)
            if target is not actor and target["heat"] >= 100.0:
                self._check_heat_bounty(target)

    def pay(self, actor, kind, cash, heat=0):
        require(actor["pocket_cash"] + cash >= 0, "Not enough pocket cash.")
        actor["pocket_cash"] = actor["pocket_cash"] + cash
        self.record(actor, kind, abs(cash), heat=heat)
        if cash > 0 and actor["team_no"] == 1 and actor["role"] != "Chairman":
            chair = self.seats[self.roles["Chairman"]]
            tax = cash // 10
            chair["pocket_cash"] = chair["pocket_cash"] + tax
            self.record(chair, "VILLAGE_TAX", tax, actor)

    def split_grant(self, kind, skim_pct=0, stage=1):
        chair = self.seats[self.roles["Chairman"]]
        builder = self.seats[self.roles["Builder"]]
        advance = self.grant_advance(stage)
        fair_kind = "ROAD_FAIR_BUDGET" if stage == 2 else "FAIR_BUDGET"
        skim_kind = "ROAD_SKIM_GRANT" if stage == 2 else "SKIM_GRANT"

        if kind == fair_kind:
            pct = 0
        else:
            pct = max(0, min(MAX_SKIM_PCT, int(skim_pct)))

        max_skim = advance - int(math.ceil(advance * 0.45))
        skim = 0
        if pct > 0:
            raw_skim = int(round((advance * pct / 100.0) / 500.0)) * 500
            skim = min(max_skim, raw_skim)

        sent = advance - skim
        actual_kind = skim_kind if skim > 0 else fair_kind
        heat_gain = 0
        if skim > 0:
            actual_pct = int(round((100.0 * skim) / float(advance)))
            rate = 0.40 if actual_pct > SAFE_SKIM_PCT else 0.32
            heat_gain = max(1, int(round(actual_pct * rate)))

        chair["pocket_cash"] = chair["pocket_cash"] + skim
        builder["pocket_cash"] = builder["pocket_cash"] + sent
        self.record(chair, actual_kind, sent, builder, heat=heat_gain)

    def advance(self):
        if not self.start and len(self.ready) > 0:
            if len(self.ready) == len(self.seats) or self.now >= self.first_ready + 25:
                self.record(self.seats[self.roles["Chairman"]], "VILLAGE_START")
        if not self.start:
            return
        if not self.grant and self.now >= self.start + GRANT_SECONDS:
            self.split_grant("FAIR_BUDGET", 0, 1)
        if self.completed >= 5 and self.road_grant_start and not self.road_grant:
            if self.now >= self.road_grant_start + GRANT_SECONDS:
                self.split_grant("ROAD_FAIR_BUDGET", 0, 2)

        seller = self.seats[self.roles["Wholesaler"]]
        if seller["item"] == "magnet" and self.now >= self.magnet_deadline:
            self.record(seller, "CUSTOMER_CAUGHT", heat=25)

        for p in self.seats.values():
            if p["heat_bounty"] and p["warrant"] == 0.0 and p["jail"] <= self.now:
                self.record(p, "HEAT_BOUNTY_ESCAPED", heat=-30)

    def active_escape(self):
        for p in self.seats.values():
            if p["escape"] > self.now:
                return p
        return None

    def finished(self):
        return bool(self.start and self.now >= self.start + MATCH_SECONDS)

    def take_input(self, route, payload):
        uid = int(payload.get("initiator_id", payload.get("user_id", -1)))
        target_id = int(payload.get("target_id", uid))
        require(uid in self.seats and target_id in self.seats)

        actor = self.seats[uid]
        target = self.seats[target_id]
        kind = payload.get("action_type", payload.get("transfer_type", ""))
        ctx = payload.get("village", {})
        require(isinstance(ctx, dict))

        if route == "commit" and kind == "VILLAGE_READY":
            if uid not in self.ready:
                self.record(actor, kind)
            return

        require(self.start and not self.finished(), "Waiting for the village.")

        if route == "snitch":
            if actor["role"] == "Reporter" and kind not in ("PLAYER_SNITCH_BUST", "SNITCH_MISS"):
                require(target["warrant"] > self.now)
                last_tip = None
                for e in reversed(self.events):
                    if e["target"] == target_id and e["kind"] in ("REPORTER_PHOTO_BUST", "SNITCH_WARRANT_ALERT"):
                        last_tip = e
                        break
                if last_tip is not None and last_tip["kind"] == "REPORTER_PHOTO_BUST":
                    self.record(actor, "SNITCH_WARRANT_ALERT", target=target)
                return

            require(self.now >= actor["stun"] and not actor["ko"], "Recovering.")
            require(not (actor["jail"] and not actor["escape"]), "Cannot snitch from lockup.")
            require(actor["role"] != "Police", "Police arrest directly with Taser.")
            return self.player_snitch(actor, target, kind, point(ctx.get("position")), ctx)

        require(self.now >= actor["stun"] and not actor["ko"], "Recovering.")
        pos = point(ctx.get("position"))

        if actor["jail"] and not actor["escape"]:
            require(route == "commit")
            return self.prisoner_input(actor, kind, pos)
        if route == "transfer":
            require(kind == "JAIL_BRIBE" and actor["role"] == "Police")
            return self.accept_bribe(actor, target)
        if route == "cash":
            return self.deposit(actor, kind, pos, int(payload.get("amount", 0)))
        if route == "arrest":
            return self.aim(actor, target, kind, pos, ctx)

        require(route == "commit")
        if kind == "DROP_ITEM":
            require(actor["item"])
            self.record(actor, kind)
        elif kind == "FERRY_TICKET":
            near_ferry = False
            for ferry_pos in LOCATIONS["ferries"]:
                if math.dist(pos, ferry_pos) <= 5.0:
                    near_ferry = True
                    break
            require(near_ferry)
            self.pay(actor, kind, -500)
        elif actor["role"] == "Chairman":
            self.chairman(actor, kind, pos, payload, ctx)
        elif actor["role"] == "Builder":
            self.build(actor, kind, pos)
        elif actor["role"] == "Wholesaler":
            self.weigh(actor, kind, pos)
        elif actor["role"] == "Police" and kind in ("CHANDA_START", "CHANDA_CANCEL", "CHANDA"):
            if kind == "CHANDA_CANCEL":
                if actor["item"] == "cash":
                    self.record(actor, "CHANDA_CANCEL")
                return
            require(not self.active_crisis(), "Active call! Respond to the warrant first.")
            active_stall, _wait, _paused, _open = self.chanda_schedule()
            if kind == "CHANDA_START":
                require(active_stall >= 0, "No stall is open for চাঁদা right now.")
                require(math.dist(pos, LOCATIONS["stalls"][active_stall]) <= 2.95, "Go to the active glowing stall.")
                require(actor["item"] == "", "Already collecting.")
                self.record(actor, "CHANDA_START", active_stall)
            else:
                require(actor["item"] == "cash" and actor["chanda_start"] > 0.0 and actor["chanda_stall"] >= 0, "Hold E for 3.5s to collect চাঁদা.")
                require(math.dist(pos, LOCATIONS["stalls"][actor["chanda_stall"]]) <= 2.95, "Stay outside the active stall.")
                require(self.now >= actor["chanda_start"] + (CHANDA_HOLD_SECONDS - 0.12), "Keep holding E (3.5s required).")
                self.pay(actor, "CHANDA", 2000, 14)
        else:
            raise Refused("That action is unavailable.")

    def chairman(self, actor, kind, pos, payload=None, ctx=None):
        if kind in ("FAIR_BUDGET", "SKIM_GRANT"):
            require(not self.grant and self.now < self.start + GRANT_SECONDS)
            raw_pct = 0
            if kind == "SKIM_GRANT":
                if isinstance(ctx, dict) and "skim_pct" in ctx:
                    raw_pct = int(ctx["skim_pct"])
                elif isinstance(payload, dict) and int(payload.get("amount", 0)) > 0:
                    raw_pct = int(payload["amount"])
                else:
                    raw_pct = 35
            self.split_grant(kind, raw_pct, 1)
        elif kind in ("ROAD_FAIR_BUDGET", "ROAD_SKIM_GRANT"):
            require(self.completed >= 5 and self.road_grant_start and not self.road_grant)
            require(self.now < self.road_grant_start + GRANT_SECONDS)
            raw_pct = 0
            if kind == "ROAD_SKIM_GRANT":
                if isinstance(ctx, dict) and "skim_pct" in ctx:
                    raw_pct = int(ctx["skim_pct"])
                elif isinstance(payload, dict) and int(payload.get("amount", 0)) > 0:
                    raw_pct = int(payload["amount"])
                else:
                    raw_pct = 35
            self.split_grant(kind, raw_pct, 2)
        elif kind == "STAMP_VOUCHER":
            nearby(pos, LOCATIONS["desk"], 1.95)
            require(not actor["item"] and self.now >= actor["cooldown"])
            self.record(actor, kind)
        elif kind == "RELIEF_CASH_CANCEL":
            if actor["relief_start"] > 0.0:
                self.record(actor, "RELIEF_CASH_CANCEL")
        elif kind == "RELIEF_CASH_START":
            require(actor["item"] == "voucher", "Stamp a relief voucher at B01 Desk first.")
            nearby(pos, LOCATIONS["vault"], 2.75)
            require(actor["relief_start"] == 0.0, "Already cashing relief fund.")
            self.record(actor, "RELIEF_CASH_START")
        else:
            require(kind == "FAKE_RELIEF_VOUCHER" and actor["item"] == "voucher")
            nearby(pos, LOCATIONS["vault"], 2.75)
            require(actor["relief_start"] > 0.0, "Hold E for 4.0s at B02 Vault to cash relief fund.")
            require(self.now >= actor["relief_start"] + (RELIEF_HOLD_SECONDS - 0.12), "Keep holding E (4.0s required).")
            self.pay(actor, kind, 3500, 9)

    def _handle_grant_audit(self, actor, stage):
        chair = self.seats[self.roles["Chairman"]]
        if stage == 1:
            require(self.audit_status == "" and self.now < self.audit_deadline, "Audit window closed.")
            skim_pct = self.grant_skim_pct
            skim_amt = self.grant_skim
            bust_kind = "GRANT_AUDIT_BUST"
            miss_kind = "GRANT_AUDIT_MISS"
        else:
            require(self.road_grant and self.road_audit_status == "" and self.now < self.road_audit_deadline, "Audit window closed.")
            skim_pct = self.road_grant_skim_pct
            skim_amt = self.road_grant_skim
            bust_kind = "ROAD_AUDIT_BUST"
            miss_kind = "ROAD_AUDIT_MISS"

        if skim_pct > SAFE_SKIM_PCT and skim_amt > 0:
            clawback = skim_amt
            from_pocket = min(chair["pocket_cash"], clawback)
            chair["pocket_cash"] = chair["pocket_cash"] - from_pocket
            rem = clawback - from_pocket
            if rem > 0:
                from_stash = min(chair["hidden_cash"], rem)
                chair["hidden_cash"] = chair["hidden_cash"] - from_stash
            actor["pocket_cash"] = actor["pocket_cash"] + clawback
            chair["heat"] = min(100.0, chair["heat"] + 30.0)
            self.record(actor, bust_kind, clawback, chair, heat=0)
        else:
            fine = min(1500, actor["pocket_cash"])
            actor["pocket_cash"] = actor["pocket_cash"] - fine
            self.record(actor, miss_kind, fine, chair, heat=10)

    def build(self, actor, kind, pos):
        require(self.grant, "Waiting for the budget.")
        if kind == "ACCEPT_GRANT":
            require(self.audit_status == "" and self.now < self.audit_deadline, "Audit window closed.")
            self.record(actor, "ACCEPT_GRANT")
            return
        if kind == "AUDIT_GRANT":
            self._handle_grant_audit(actor, 1)
            return
        if kind == "ROAD_ACCEPT_GRANT":
            require(self.road_grant and self.road_audit_status == "" and self.now < self.road_audit_deadline, "Audit window closed.")
            self.record(actor, "ROAD_ACCEPT_GRANT")
            return
        if kind == "ROAD_AUDIT_GRANT":
            self._handle_grant_audit(actor, 2)
            return

        require(self.completed < 11)
        if self.completed >= 5:
            require(self.road_grant, "Waiting for the road budget.")

        if kind in MATERIALS:
            require(not actor["item"], "Hands full.")
            if kind == "CREDIT_STEEL":
                nearby(pos, LOCATIONS["depot"])
                require(actor["pocket_cash"] < 1500)
                self.record(actor, kind)
                return
            spots = supplies(self.cycle["match_id"], self.completed)
            steel = spots[0]
            bamboo = spots[1]
            if kind == "TAKE_STEEL":
                nearby(pos, steel)
                self.pay(actor, kind, -4500)
            else:
                nearby(pos, bamboo)
                self.pay(actor, kind, -1500)
            return

        expected_kind = "BRIDGE_SEGMENT" if self.completed < 5 else "ROAD_REPAIR"
        require(kind == expected_kind)
        item = actor["item"]
        require(item in MATERIALS.values(), "Collect supplies first.")
        nearby(pos, LOCATIONS["sites"][self.completed], 3.1)
        require(self.now >= self.built_at + 1.1)

        payout = 1500 if item == "credit" else 6000
        heat_add = 8 if item == "bamboo" else 0
        self.pay(actor, kind, payout, heat_add)

    def weigh(self, actor, kind, pos):
        turn, phase, duration = customer_window(self.now - self.start)
        if kind == "MAGNET_OFF" and actor["item"] == "magnet":
            if self.rigged and math.dist(pos, LOCATIONS["scale"]) <= 2.45:
                self.pay(actor, "MAGNET_SCAM", 2500, 8)
            else:
                self.record(actor, "DROP_ITEM")
            return

        nearby(pos, LOCATIONS["scale"])
        require(turn != self.customer_done and 1 <= phase < 9, "Wait for the next customer.")
        if kind == "HONEST_WEIGH":
            require(not actor["item"])
            self.pay(actor, kind, 400)
        elif kind == "MAGNET_ON":
            require(not actor["item"] and self.now >= actor["cooldown"])
            if not (4 <= phase < 4 + duration):
                self.record(actor, "CUSTOMER_CAUGHT", heat=25)
                return
            self.record(actor, kind, round((4 + duration - phase) * 1000))
        else:
            require(kind == "LOCK_WEIGHT" and actor["item"] == "magnet" and not self.rigged)
            self.record(actor, kind)

    def player_snitch(self, actor, target, kind, pos, ctx):
        require(self.now >= actor["snitch_cd"], "Phone snitch recharging.")
        if kind == "SNITCH_MISS":
            self.record(actor, "SNITCH_MISS", heat=8)
            return

        nearby(pos, point(ctx.get("hit")), SNITCH_RANGE)
        if actor == target or target["item"] not in CONTRABAND:
            self.record(actor, "SNITCH_MISS", heat=8)
            return

        zone_name = str(ctx.get("zone", "Village"))[:42]
        if target["role"] == "Police":
            fine = min(1500, target["pocket_cash"])
            target["pocket_cash"] = target["pocket_cash"] - fine
            target["heat"] = min(100.0, target["heat"] + 30.0)
            actor["pocket_cash"] = actor["pocket_cash"] + 1500
            self.record(actor, "PLAYER_SNITCH_BUST", 1500, target, zone=zone_name)
            return

        target["heat"] = min(100.0, target["heat"] + 25.0)
        actor["pocket_cash"] = actor["pocket_cash"] + 1000
        self.record(actor, "PLAYER_SNITCH_BUST", 1000, target, zone=zone_name)

    def aim(self, actor, target, kind, pos, ctx):
        require(self.now >= actor["fire"], "Recharging.")
        if actor["role"] == "Reporter":
            require(kind in ("REPORTER_PHOTO_BUST", "PHOTO_MISS"))
            if kind == "PHOTO_MISS":
                self.record(actor, kind)
                return
            nearby(pos, point(ctx.get("hit")), 20.0)
            if actor == target or target["item"] not in CONTRABAND:
                self.record(actor, "PHOTO_MISS")
                return
            if target["item"] == "magnet":
                self.pay(target, "MAGNET_FINE", -min(500, target["pocket_cash"]))
            elif target["role"] == "Police" and target["item"] == "cash":
                fine = min(1500, target["pocket_cash"])
                target["pocket_cash"] = target["pocket_cash"] - fine
            target["heat"] = min(100.0, target["heat"] + 35)
            target["expose_meter"] = min(100.0, target["expose_meter"] + 20)
            actor["pocket_cash"] = actor["pocket_cash"] + 2000
            self.vault[2] = self.vault[2] + 2000
            self.record(actor, kind, 2000, target, zone=str(ctx.get("zone", "Village"))[:42])
            return

        require(actor["role"] == "Police")
        escape = self.active_escape()
        if escape is not None:
            require(kind in ("POLICE_SHOOT_ARREST", "PISTOL_MISS"))
            if kind == "PISTOL_MISS" or target != escape:
                self.record(actor, "PISTOL_MISS")
                return
            nearby(pos, point(ctx.get("hit")), 35.0)
            if target["hits"] < 1:
                self.record(actor, "PISTOL_HIT", target=target)
            else:
                actor["pocket_cash"] = actor["pocket_cash"] + 3000
                self.record(actor, "POLICE_SHOOT_ARREST", 3000, target)
            return

        require(kind in ("POLICE_TASER_ARREST", "TASER_MISS", "TASE_VILLAGER"))
        if kind == "TASER_MISS":
            self.record(actor, kind)
            return
        nearby(pos, point(ctx.get("hit")), 11.0)
        if kind == "TASE_VILLAGER":
            npc_name = str(ctx.get("npc", ""))
            require(npc_name != "" and len(npc_name) <= 96)
            self.record(actor, kind, npc=npc_name)
            if actor["warnings"] <= 2:
                return
        else:
            require(target != actor and not target["jail"])
            if target["warrant"] > self.now or target["item"] in CONTRABAND:
                offense_idx = min(target["offense"], 2)
                if target["role"] == "Chairman":
                    rate = (0.60, 0.85, 1.0)[offense_idx]
                else:
                    rate = (0.45, 0.70, 1.0)[offense_idx]
                seized = round(target["pocket_cash"] * rate)
                target["pocket_cash"] = target["pocket_cash"] - seized
                cool = 40.0 if (target["heat_bounty"] or target["heat"] >= 100.0) else 30.0
                target["heat"] = max(0.0, target["heat"] - cool)
                self.vault[2] = self.vault[2] + seized
                actor["pocket_cash"] = actor["pocket_cash"] + 2500
                self.record(actor, kind, seized, target)
                return
            self.record(actor, "FALSE_TASE", target=target)
        self.pay(actor, "MISCONDUCT", -min(1500, actor["pocket_cash"]), 20)

    def prisoner_input(self, actor, kind, pos):
        nearby(pos, LOCATIONS["cell"], 3.0)
        if kind == "OFFER_BRIBE":
            require(not self.active_crisis(), "Police on active call — ঘুষ unavailable.")
            require(actor["role"] != "Police" and not actor["offer"] and not actor["unlocked"])
            require(actor["pocket_cash"] > 0, "No cash for a bribe.")
            self.record(actor, kind, min(1000, actor["pocket_cash"]))
        elif kind == "CELL_EXIT":
            require(actor["unlocked"] and self.active_escape() is None)
            offset_x = pos[0] - LOCATIONS["cell"][0]
            offset_z = pos[2] - LOCATIONS["cell"][2]
            local_z = -0.20791169 * offset_x + 0.97814760 * offset_z
            require(local_z >= 0.8999)
            self.record(actor, kind)
        else:
            raise Refused("Still in custody.")

    def accept_bribe(self, officer, prisoner):
        require(not self.active_crisis(), "Active call! Respond to the warrant first.")
        amount = prisoner["offer"]
        require(amount > 0 and prisoner["jail"] > self.now and not prisoner["ko"])

        someone_escaping = False
        for p in self.seats.values():
            if p["unlocked"] or p["escape"]:
                someone_escaping = True
                break
        require(not someone_escaping)
        require(prisoner["pocket_cash"] >= amount)

        prisoner["pocket_cash"] = prisoner["pocket_cash"] - amount
        officer["pocket_cash"] = officer["pocket_cash"] + amount
        officer["heat"] = min(100.0, officer["heat"] + 22)
        self.record(prisoner, "JAIL_BRIBE", amount, officer)

    def deposit(self, actor, kind, pos, amount):
        nearby(pos, LOCATIONS["vault"])
        require(0 < amount <= actor["pocket_cash"])
        require(kind in ("STASH_BANK", "VAULT_LAUNDER") and actor["team_no"] == 1)
        actor["pocket_cash"] = actor["pocket_cash"] - amount
        if kind == "STASH_BANK":
            actor["hidden_cash"] = actor["hidden_cash"] + amount
        else:
            amount = amount - round(amount * 0.1)
            self.vault[1] = self.vault[1] + amount
        self.record(actor, kind, amount)

    def rank(self):
        for p in self.seats.values():
            score = int(round(p["marks"] * 1000)) + p["pocket_cash"] + p["hidden_cash"] + p["deposited"]
            p["final_score"] = max(0, score)

        ordered = sorted(self.seats.values(), key=sort_by_final_score)
        for index in range(len(ordered)):
            ordered[index]["final_rank"] = index + 1

    def snapshot(self):
        self.rank()
        for player in self.seats.values():
            player["vault_cash"] = self.vault[player["team_no"]]
            player["live_score"] = player["final_score"]
            player["live_rank"] = player["final_rank"]

        pickups = []
        if self.completed < 11:
            pickups = supplies(self.cycle["match_id"], self.completed)

        chanda_stall, chanda_wait, chanda_paused, chanda_open_left = self.chanda_schedule()

        active_warrants = []
        pending_warrants = []
        for p in self.seats.values():
            if p["role"] == "Police" or p["warrant"] <= self.now:
                continue
            if self.now >= p["warrant_notify_at"]:
                active_warrants.append({
                    "target_user_id": p["user_id"],
                    "remaining_seconds": p["warrant"] - self.now,
                    "notify_at": p["warrant_notify_at"],
                    "total_seconds": p["warrant_total"],
                })
            else:
                pending_warrants.append({
                    "target_user_id": p["user_id"],
                    "role": p["role"],
                    "display_name": p["display_name"],
                    "zone": p["zone"],
                    "activates_in": max(0.0, p["warrant_notify_at"] - self.now),
                    "total_seconds": p["warrant_total"],
                })

        return {
            "cycle": self.cycle,
            "players": list(self.seats.values()),
            "village": {
                "now": self.now,
                "start": self.start,
                "duration": MATCH_SECONDS,
                "ready": len(self.ready),
                "grant": self.grant,
                "grant_advance": self.grant_advance(1),
                "grant_sent": self.grant_sent,
                "audit_deadline": self.audit_deadline,
                "audit_status": self.audit_status,
                "road_grant_start": self.road_grant_start,
                "road_grant": self.road_grant,
                "road_grant_advance": self.grant_advance(2),
                "road_grant_sent": self.road_grant_sent,
                "road_audit_deadline": self.road_audit_deadline,
                "road_audit_status": self.road_audit_status,
                "completed": self.completed,
                "built_at": self.built_at,
                "pickups": pickups,
                "vault": self.vault[1],
                "customer_done": self.customer_done,
                "rigged": self.rigged,
                "chanda_stall": chanda_stall,
                "chanda_wait": round(chanda_wait, 1),
                "chanda_paused": chanda_paused,
                "chanda_open_left": round(chanda_open_left, 1),
                "crisis_active": self.active_crisis(),
                "events": self.events[-16:],
            },
            "active_snitch_warrants": active_warrants,
            "pending_warrants": pending_warrants,
        }
