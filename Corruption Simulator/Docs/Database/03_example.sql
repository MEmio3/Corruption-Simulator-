-- A small slice of a Solo match. Prices are examples.
INSERT INTO account (user_id, email, username) VALUES
(1,'r@example.test','rafi'), (2,'m@example.test','mina'),
(3,'t@example.test','tuli'), (4,'b@example.test','babu'),
(5,'n@example.test','nilu');
INSERT INTO player VALUES (1,'Rafi'), (2,'Mina'), (3,'Tuli'), (4,'Babu'), (5,'Nilu');
INSERT INTO game_match VALUES (1,'TEA750','Solo','Playing',NOW());
INSERT INTO membership (match_id, user_id) VALUES (1,1),(1,2),(1,3),(1,4),(1,5);
INSERT INTO game_round (match_id, round_no, map_id, phase, budget)
VALUES (1,1,1,'Build & Scheme',80000);
INSERT INTO participation (match_id, round_no, user_id, role_id)
VALUES (1,1,1,2),(1,1,2,1),(1,1,3,3),(1,1,4,4),(1,1,5,2);
INSERT INTO bid VALUES (1,1,1,65000,'Steel',500,'Passed'),(1,1,5,72000,'Mixed',0,NULL);
INSERT INTO project_section VALUES (1,1,'Whole bridge',1,'Frame');
INSERT INTO game_action (match_id,round_no,initiator_id,target_id,action_type,amount,success)
VALUES (1,1,1,3,'Buy rods',300,TRUE),(1,1,1,3,'Buy rods',200,TRUE);

-- Who is doing what?
SELECT player.display_name, game_role.role_name
FROM participation
JOIN player ON participation.user_id = player.user_id
JOIN game_role ON participation.role_id = game_role.role_id
WHERE match_id = 1 AND round_no = 1;

-- Public tender board. Keep the actual envelope amount private.
SELECT player.display_name, price, promised_quality, envelope > 0 AS thick_card, sample_result
FROM bid JOIN player ON bid.bidder_id = player.user_id
WHERE match_id = 1 AND round_no = 1
ORDER BY price;

-- Two purchases from the same person, worth 500 together.
SELECT initiator_id, target_id, COUNT(*) AS purchases, SUM(amount) AS total_paid
FROM game_action
WHERE match_id = 1 AND round_no = 1 AND action_type = 'Buy rods' AND success = TRUE
GROUP BY initiator_id, target_id;
