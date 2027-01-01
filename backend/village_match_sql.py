# File: backend/village_match_sql.py
# Transaction adapter for live village rooms on the existing Flask endpoints.
# The match row serializes simultaneous delivery, drop, photo and arrest requests.
import time
from collections import OrderedDict

from flask import current_app, jsonify, request

from database_connection import open_database_connection, open_dictionary_cursor, close_database_resources
from village_match_rules import VillageRound, Refused

# The frozen TIMESTAMP column has whole-second resolution. Retain subsecond times
# and short-lived presentation details for active games in the single Flask server.
# Durable balances, rankings and all actions remain in MySQL across restarts.
_recent = OrderedDict()


def read_cycle(cursor, match_id):
    cursor.execute(
        "SELECT match_id, status, join_code, mode, treasury_total AS syndicate_quota_taka "
        "FROM GAME_MATCH WHERE match_id=%s FOR UPDATE", (match_id,))
    cycle = cursor.fetchone()
    if not cycle:
        return None
    cursor.execute(
        "SELECT r.round_no, r.phase, r.outcome, r.daily_event, p.project_id, p.project_type, "
        "p.budget AS government_grant_taka, first_project.budget AS opening_budget "
        "FROM ROUND r JOIN PROJECT p ON p.project_id=r.project_id "
        "JOIN ROUND opening ON opening.match_id=r.match_id AND opening.round_no=1 "
        "JOIN PROJECT first_project ON first_project.project_id=opening.project_id "
        "WHERE r.match_id=%s ORDER BY r.round_no DESC LIMIT 1", (match_id,))
    current = cursor.fetchone()
    if not current or not current["phase"].startswith("VILLAGE_"):
        return None
    cycle.update(current)
    return cycle


def read_players(cursor, cycle):
    cursor.execute(
        "SELECT p.user_id, u.display_name, r.role_id, r.role_name, r.type AS role_faction, "
        "j.team_no, t.team_name, t.vault_cash, p.pocket_cash, p.hidden_cash, p.heat, "
        "p.expose_meter, j.final_rank, j.final_score FROM PLAYS p "
        "JOIN PLAYER u ON u.user_id=p.user_id JOIN ROLE r ON r.role_id=p.role_id "
        "JOIN JOINS j ON j.user_id=p.user_id AND j.match_id=p.match_id "
        "JOIN TEAM t ON j.match_id=t.match_id AND j.team_no=t.team_no "
        "WHERE p.match_id=%s AND p.round_no=%s ORDER BY j.team_no, p.user_id",
        (cycle["match_id"], cycle["round_no"]))
    return cursor.fetchall()


def read_events(cursor, match_id):
    cursor.execute(
        "SELECT act_id AS id, initiator_id AS actor, target_id AS target, "
        "action_type AS kind, amount, UNIX_TIMESTAMP(created_at) AS at_sec "
        "FROM ACTS WHERE match_id=%s AND success=TRUE ORDER BY act_id", (match_id,))
    events = cursor.fetchall()
    for event in events:
        event["at"] = float(event.pop("at_sec"))
        details = _recent.get((match_id, event["id"]))
        if details:
            event.update(details)
    return events


def write_actions(cursor, game):
    """Save all effects, including both sides of taxes, arrests and bribes."""
    match_id = game.cycle["match_id"]
    round_no = game.cycle["round_no"]
    for event in game.pending:
        cursor.execute(
            "INSERT INTO ACTS (match_id, round_no, initiator_id, target_id, action_type, "
            "amount, success, heat_delta, created_at) VALUES (%s,%s,%s,%s,%s,%s,TRUE,%s,FROM_UNIXTIME(%s))",
            (match_id, round_no, event["actor"], event["target"], event["kind"],
             event["amount"], event["heat"], int(event["at"])))
        event["id"] = cursor.lastrowid
        _recent[(match_id, event["id"])] = {
            k: event[k] for k in ("at", "zone", "npc") if k in event
        }
        if len(_recent) > 8192:
            _recent.popitem(last=False)
        if event["kind"] == "VILLAGE_START":
            cursor.execute("UPDATE GAME_MATCH SET started_at=FROM_UNIXTIME(%s) WHERE match_id=%s",
                           (int(game.start), match_id))
    for p in game.seats.values():
        cursor.execute(
            "UPDATE PLAYS SET pocket_cash=%s, hidden_cash=%s, heat=%s, expose_meter=%s "
            "WHERE match_id=%s AND round_no=%s AND user_id=%s",
            (p["pocket_cash"], p["hidden_cash"], p["heat"], p["expose_meter"],
             match_id, round_no, p["user_id"]))
    for team_no, balance in game.vault.items():
        cursor.execute("UPDATE TEAM SET vault_cash=%s WHERE match_id=%s AND team_no=%s",
                       (balance, match_id, team_no))
    phase = "VILLAGE_LOADING"
    if game.start:
        phase = "VILLAGE_GRANT"
    if game.grant:
        phase = "VILLAGE_PLAY"
    if phase != game.cycle["phase"]:
        cursor.execute("UPDATE ROUND SET phase=%s WHERE match_id=%s AND round_no=%s",
                       (phase, match_id, round_no))
        game.cycle["phase"] = phase


def next_quota(cursor, game, definitions, roll, pick_event):
    """Carry over all five seats. Three cumulative goals share one opening grant."""
    cycle = game.cycle
    match_id = cycle["match_id"]
    old = cycle["round_no"]
    config = definitions[old + 1]
    target = cycle["syndicate_quota_taka"] + roll(config["quota_min_taka"], config["quota_max_taka"])
    result = "MET" if game.vault[1] >= cycle["syndicate_quota_taka"] else "CARRIED"
    cursor.execute("UPDATE ROUND SET outcome=%s WHERE match_id=%s AND round_no=%s",
                   (result, match_id, old))
    cursor.execute("INSERT INTO PROJECT (project_type, map_name, budget) VALUES (%s,%s,0)",
                   (config["project_type"], "Village_Map_corruption"))
    project_id = cursor.lastrowid
    event = pick_event(cursor, match_id)["event_name"]
    cursor.execute(
        "INSERT INTO ROUND (match_id,round_no,project_id,phase,daily_event) VALUES (%s,%s,%s,%s,%s)",
        (match_id, old + 1, project_id, "VILLAGE_PLAY", event))
    cursor.execute(
        "INSERT INTO PLAYS (user_id,match_id,round_no,role_id,pocket_cash,hidden_cash,heat,expose_meter) "
        "SELECT user_id,match_id,%s,role_id,pocket_cash,hidden_cash,heat,expose_meter "
        "FROM PLAYS WHERE match_id=%s AND round_no=%s", (old + 1, match_id, old))
    cursor.execute("UPDATE GAME_MATCH SET treasury_total=%s WHERE match_id=%s", (target, match_id))
    cycle.update(round_no=old + 1, project_id=project_id, daily_event=event,
                 government_grant_taka=0, project_type=config["project_type"],
                 syndicate_quota_taka=target, outcome=None)


def finish(cursor, game):
    """Commit every individual rank (#1-#5) and FINISHED together before summary is displayed."""
    game.rank()
    cycle = game.cycle
    match_id = cycle["match_id"]
    ordered = sorted(game.seats.values(), key=lambda p: (p["final_rank"], p["user_id"]))
    winner = ordered[0]
    outcome = ("WINNER: %s (%s)" % (winner["display_name"], winner["role"]))[:80]
    for seat in game.seats.values():
        cursor.execute("UPDATE JOINS SET final_score=%s,final_rank=%s WHERE match_id=%s AND user_id=%s",
                       (seat["final_score"], seat["final_rank"], match_id, seat["user_id"]))
    cursor.execute("UPDATE ROUND SET phase='VILLAGE_DONE', outcome=%s WHERE match_id=%s AND round_no=%s",
                   (outcome, match_id, cycle["round_no"]))
    cursor.execute("UPDATE GAME_MATCH SET status='FINISHED' WHERE match_id=%s", (match_id,))
    cycle.update(status="FINISHED", outcome=outcome, phase="VILLAGE_DONE")


def serve_village(match_id, route, definitions, roll, pick_event):
    """Preserve the original API for non-village clients using the old cycle flow."""
    connection = None
    cursor = None
    try:
        connection = open_database_connection(use_live_pool=True)
        cursor = open_dictionary_cursor(connection)
        cycle = read_cycle(cursor, match_id)
        if cycle is None:
            return None
        seats = read_players(cursor, cycle)
        if len(seats) != 5 or cycle["status"] == "ABORTED":
            return jsonify(ok=False, message="The village room has closed."), 409
        history = read_events(cursor, match_id)
        game = VillageRound(cycle, seats, history, time.time())
        error = ""
        if cycle["status"] == "IN_PROGRESS":
            game.advance()
            if route != "state" and not game.finished():
                try:
                    game.take_input(route, request.get_json(silent=True) or {})
                    game.advance()
                except Refused as reason:
                    error = str(reason)
                except (TypeError, ValueError, OverflowError, AttributeError):
                    connection.rollback()
                    return jsonify(ok=False, message="Invalid move."), 400
            if game.pending:
                write_actions(cursor, game)
            if game.finished():
                finish(cursor, game)
        elif route != "state":
            error = "Match finished."
        connection.commit()
        return jsonify(ok=not error, message=error, **game.snapshot()), 409 if error else 200
    except Exception:
        if connection is not None:
            connection.rollback()
        current_app.logger.exception("Village transaction failed")
        return jsonify(ok=False, message="Could not save this move."), 500
    finally:
        close_database_resources(cursor, connection)
