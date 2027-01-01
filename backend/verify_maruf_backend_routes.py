# File: backend/verify_maruf_backend_routes.py
# Purpose: End-to-end automated verifier exercising ALL 7 of Maruf's CSE370 SQL features
#          (#4, #6, #7, #8, #9, #10, #11) against a live MySQL database (zero ORM!).

import sys
from app import application


def assert_condition(condition_value, failure_message):
    if not condition_value:
        raise AssertionError("TEST FAILED: " + failure_message)


def run_all_backend_tests():
    test_client = application.test_client()

    # 1. Health check & seeded roles verification
    health_response = test_client.get("/api/health")
    health_json = health_response.get_json()
    assert_condition(health_response.status_code == 200, "Health endpoint failed: " + str(health_json))
    assert_condition(health_json["seeded_roles"] >= 5, "Expected at least 5 seeded roles")
    print("[PASS] 1. MySQL Health Check -> seeded_roles =", health_json["seeded_roles"])

    # Provision 6 test players (5 for the room + 1 to test the 5-player capacity guard!)
    player_ids = []
    test_usernames = [
        ("chairman_maruf", "Chairman Maruf"),
        ("builder_karim", "Contractor Karim"),
        ("wholesaler_rahim", "Wholesaler Rahim"),
        ("police_oc_jamal", "Police OC Jamal"),
        ("reporter_nadim", "Reporter Nadim"),
        ("extra_spectator", "Extra Player 6"),
    ]
    for i in range(len(test_usernames)):
        username_value = test_usernames[i][0]
        display_value = test_usernames[i][1]
        user_response = test_client.post(
            "/api/dev/quick_player",
            json={"username": username_value, "display_name": display_value},
        )
        user_json = user_response.get_json()
        assert_condition(user_json["ok"] is True, "Could not create test player: " + username_value)
        player_ids.append(int(user_json["user_id"]))

    chairman_id = player_ids[0]
    builder_id = player_ids[1]
    wholesaler_id = player_ids[2]
    police_id = player_ids[3]
    reporter_id = player_ids[4]
    extra_player_id = player_ids[5]

    # 2. Feature #4: Create PRIVATE_ROOM, join 4 teammates, block 6th player, check 4-table roster
    create_response = test_client.post(
        "/api/matches/create",
        json={"user_id": chairman_id, "mode": "PRIVATE_ROOM", "team_no": 1},
    )
    create_json = create_response.get_json()
    assert_condition(create_response.status_code == 201, "Match create failed: " + str(create_json))
    match_id = int(create_json["match_id"])
    join_code = create_json["join_code"]

    seat_assignments = [
        (builder_id, 1),
        (wholesaler_id, 1),
        (police_id, 2),
        (reporter_id, 2),
    ]
    for i in range(len(seat_assignments)):
        join_response = test_client.post(
            "/api/matches/join",
            json={
                "user_id": seat_assignments[i][0],
                "join_code": join_code,
                "team_no": seat_assignments[i][1],
            },
        )
        assert_condition(join_response.status_code == 200, "Join failed for seat " + str(i))

    # 6th player MUST be rejected cleanly with HTTP 409
    overflow_response = test_client.post(
        "/api/matches/join",
        json={"user_id": extra_player_id, "join_code": join_code},
    )
    assert_condition(overflow_response.status_code == 409, "Expected 409 room full for 6th player")

    roster_response = test_client.get("/api/matches/" + str(match_id) + "/roster")
    roster_json = roster_response.get_json()
    assert_condition(roster_json["player_count"] == 5, "Expected 5 seated players in roster")
    print("[PASS] 2. Feature #4 Lobby & Match Management -> match_id =", match_id, "join_code =", join_code)

    # 3. Feature #6 & #11: Start Cycle 1 (Bridge B05, randomized grant & quota, explicit 5 roles)
    cycle1_response = test_client.post(
        "/api/matches/" + str(match_id) + "/cycles/start",
        json={
            "round_no": 1,
            "role_assignments": {
                str(chairman_id): 1,
                str(builder_id): 2,
                str(wholesaler_id): 3,
                str(police_id): 4,
                str(reporter_id): 5,
            },
        },
    )
    cycle1_json = cycle1_response.get_json()
    assert_condition(cycle1_response.status_code == 201, "Cycle 1 start failed: " + str(cycle1_json))
    cycle1_grant = int(cycle1_json["government_grant_taka"])
    cycle1_event_name = cycle1_json["daily_event"]["event_name"]
    assert_condition(cycle1_grant >= 36000 and cycle1_grant <= 56000, "Grant outside randomized range")
    print("[PASS] 3. Feature #6/#11 Cycle 1 Started -> grant =", cycle1_grant, "event =", cycle1_event_name)

    # 4. Feature #10: Opening 20s Chairman -> Contractor bKash split + Contractor -> Wholesaler Bamboo!
    bkash_response = test_client.post(
        "/api/matches/" + str(match_id) + "/interactions/transfer",
        json={
            "initiator_id": chairman_id,
            "target_id": builder_id,
            "action_type": "CONTRACT_BKASH",
            "amount": 20000,
            "initiator_heat_delta": 10.0,
            "target_heat_delta": 0.0,
        },
    )
    assert_condition(bkash_response.status_code == 201, "bKash transfer failed: " + str(bkash_response.get_json()))

    bamboo_response = test_client.post(
        "/api/matches/" + str(match_id) + "/interactions/transfer",
        json={
            "initiator_id": builder_id,
            "target_id": wholesaler_id,
            "action_type": "BUY_BAMBOO_MIDDLEMAN",
            "amount": 8000,
            "initiator_heat_delta": 18.0,
            "target_heat_delta": 12.0,
        },
    )
    assert_condition(bamboo_response.status_code == 201, "Bamboo rotation failed: " + str(bamboo_response.get_json()))
    print("[PASS] 4. Feature #10 Circular Economy Transfers -> Chairman->Builder (20k) & Builder->Wholesaler (8k)")

    # 5. Feature #7: Commit Wholesaler Magnet Scam + Police Stall Chanda + Check GROUP BY Summary
    magnet_response = test_client.post(
        "/api/matches/" + str(match_id) + "/actions/commit",
        json={
            "initiator_id": wholesaler_id,
            "action_type": "MAGNET_SCALE_SCAM",
            "cash_delta": 4500,
            "amount": 4500,
            "heat_delta": 18.0,
        },
    )
    assert_condition(magnet_response.status_code == 201, "Magnet scam commit failed")

    chanda_response = test_client.post(
        "/api/matches/" + str(match_id) + "/actions/commit",
        json={
            "initiator_id": police_id,
            "action_type": "POLICE_STALL_CHANDA",
            "cash_delta": 2000,
            "amount": 2000,
            "heat_delta": 14.0,
        },
    )
    assert_condition(chanda_response.status_code == 201, "Police Chanda commit failed")

    summary_response = test_client.get("/api/matches/" + str(match_id) + "/actions/summary")
    summary_json = summary_response.get_json()
    assert_condition(len(summary_json["action_breakdown"]) >= 4, "Expected >= 4 action types in summary")
    print("[PASS] 5. Feature #7 Corruption Actions & GROUP BY Summary ->", len(summary_json["action_breakdown"]), "action types")

    # 6. Feature #8: Snitch -> 40s Capture Warrant -> 1st Taser Arrest (45%) -> 2nd Repeat Arrest (70%)!
    snitch_response = test_client.post(
        "/api/matches/" + str(match_id) + "/snitch",
        json={
            "initiator_id": reporter_id,
            "target_id": wholesaler_id,
            "action_type": "SNITCH_WARRANT_ALERT",
            "heat_spike": 35.0,
        },
    )
    snitch_json = snitch_response.get_json()
    assert_condition(snitch_response.status_code == 201, "Snitch warrant failed: " + str(snitch_json))
    assert_condition(snitch_json["warrant"]["duration_seconds"] == 40.0, "Expected 40s capture warrant")

    arrest1_response = test_client.post(
        "/api/matches/" + str(match_id) + "/arrest",
        json={
            "initiator_id": police_id,
            "target_id": wholesaler_id,
            "action_type": "POLICE_TASER_ARREST",
        },
    )
    arrest1_json = arrest1_response.get_json()
    assert_condition(arrest1_response.status_code == 201, "1st Taser arrest failed: " + str(arrest1_json))
    assert_condition(arrest1_json["offense_number"] == 1, "Expected 1st offense")
    assert_condition(arrest1_json["confiscation_rate"] == 0.45, "Expected 45% confiscation on 1st catch")
    assert_condition(arrest1_json["jail_duration_seconds"] == 25, "Expected 25s jail on 1st catch")

    # Trigger a 2nd snitch & repeat arrest to prove Repeat-Offender SQL Escalation!
    test_client.post(
        "/api/matches/" + str(match_id) + "/snitch",
        json={"initiator_id": reporter_id, "target_id": wholesaler_id, "heat_spike": 40.0},
    )
    arrest2_response = test_client.post(
        "/api/matches/" + str(match_id) + "/arrest",
        json={
            "initiator_id": police_id,
            "target_id": wholesaler_id,
            "action_type": "POLICE_SHOOT_ARREST",
        },
    )
    arrest2_json = arrest2_response.get_json()
    assert_condition(arrest2_json["offense_number"] == 2, "Expected 2nd offense escalation")
    assert_condition(arrest2_json["confiscation_rate"] == 0.70, "Expected 70% confiscation on 2nd catch")
    assert_condition(arrest2_json["jail_duration_seconds"] == 40, "Expected 40s jail on 2nd catch")

    bust_summary_response = test_client.get("/api/matches/" + str(match_id) + "/busts/summary")
    assert_condition(bust_summary_response.status_code == 200, "Busts summary failed")
    print("[PASS] 6. Feature #8 40s Warrant + Taser Arrest + Repeat-Offender Escalation (45% -> 70%!)")

    # 7. Feature #10 Jail Bribe (triggers 10s Service Pistol Chase!) + Dual Self-Join Scandal Feed
    bribe_response = test_client.post(
        "/api/matches/" + str(match_id) + "/interactions/transfer",
        json={
            "initiator_id": builder_id,
            "target_id": police_id,
            "action_type": "POLICE_GUSH_BRIBE",
            "amount": 3000,
            "initiator_heat_delta": 5.0,
            "target_heat_delta": 22.0,
        },
    )
    bribe_json = bribe_response.get_json()
    assert_condition(bribe_response.status_code == 201, "Gush bribe failed")
    assert_condition(bribe_json["triggers_10s_pistol_chase"] is True, "Expected 10s pistol chase flag")

    feed_response = test_client.get("/api/matches/" + str(match_id) + "/interactions/feed")
    feed_json = feed_response.get_json()
    assert_condition(len(feed_json["scandal_feed"]) >= 6, "Expected chronological scandal feed rows")
    print("[PASS] 7. Feature #10 Gush Bribe (10s Chase) & Dual Self-Join Scandal Feed ->", len(feed_json["scandal_feed"]), "entries")

    # 8. Feature #9: Hidden Stash (0% fee) + Syndicate Quota Vault Laundering (10% fee) + Wealth Comparison
    stash_response = test_client.post(
        "/api/matches/" + str(match_id) + "/cash/transfer",
        json={"user_id": chairman_id, "transfer_type": "STASH_BANK", "amount": 5000},
    )
    assert_condition(stash_response.status_code == 200, "Stash bank failed")

    vault_response = test_client.post(
        "/api/matches/" + str(match_id) + "/cash/transfer",
        json={"user_id": chairman_id, "transfer_type": "VAULT_LAUNDER", "amount": 10000},
    )
    vault_json = vault_response.get_json()
    assert_condition(vault_response.status_code == 200, "Vault launder failed")
    assert_condition(vault_json["laundering_fee_taka"] == 1000, "Expected 10% laundering fee = 1000")
    assert_condition(vault_json["net_credited_taka"] == 9000, "Expected 9000 credited to vault")

    wealth_response = test_client.get("/api/matches/" + str(match_id) + "/wealth/comparison")
    wealth_json = wealth_response.get_json()
    assert_condition(len(wealth_json["teams"]) == 2, "Expected Syndicate vs Authorities comparison")
    print("[PASS] 8. Feature #9 Stash + 10% Syndicate Vault Laundering & Wealth Comparison")

    # 9. Feature #6 & #11: Cycle 2 Rollover (subquery carry-over + non-repeating Daily Event + Timeline!)
    cycle2_response = test_client.post(
        "/api/matches/" + str(match_id) + "/cycles/start",
        json={"round_no": 2},
    )
    cycle2_json = cycle2_response.get_json()
    assert_condition(cycle2_response.status_code == 201, "Cycle 2 rollover failed: " + str(cycle2_json))
    cycle2_event_name = cycle2_json["daily_event"]["event_name"]
    assert_condition(cycle2_event_name != cycle1_event_name, "Cycle 2 Daily Event repeated Cycle 1!")

    state_response = test_client.get("/api/matches/" + str(match_id) + "/state")
    state_json = state_response.get_json()
    chairman_found = False
    for i in range(len(state_json["players"])):
        if int(state_json["players"][i]["user_id"]) == chairman_id:
            chairman_found = True
            assert_condition(
                int(state_json["players"][i]["hidden_cash"]) == 5000,
                "Expected Chairman hidden_cash = 5000 carried over into Cycle 2!",
            )
    assert_condition(chairman_found, "Chairman missing from Cycle 2 state")

    timeline_response = test_client.get("/api/matches/" + str(match_id) + "/events/timeline")
    timeline_json = timeline_response.get_json()
    assert_condition(len(timeline_json["timeline"]) == 2, "Expected 2 cycles in events timeline")
    print("[PASS] 9. Feature #6/#11 Cycle 2 Carry-Over & Non-Repeating Event ->", cycle2_event_name)
    print("\nALL_MARUF_7_SQL_FEATURES_PASSED=TRUE")


if __name__ == "__main__":
    try:
        run_all_backend_tests()
    except Exception as test_error:
        print(str(test_error))
        sys.exit(1)
