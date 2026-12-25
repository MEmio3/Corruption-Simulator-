-- MySQL 8.4 additive gameplay schema for Corruption Simulator (CSC 370 3NF design).
-- Safe to run repeatedly on an existing database: never drops or resets accounts/players.
-- Matches Docs/Database/01_schema.sql and Docs/Database/02_catalog.sql (10 documented roles).

CREATE TABLE IF NOT EXISTS game_match (
    match_id INT AUTO_INCREMENT,
    join_code VARCHAR(10) NOT NULL UNIQUE,
    game_mode VARCHAR(10) NOT NULL CHECK (game_mode IN ('Solo','Duos','Trios','Squads')),
    match_status VARCHAR(20) NOT NULL,
    started_at DATETIME,
    PRIMARY KEY (match_id)
);

CREATE TABLE IF NOT EXISTS team (
    match_id INT,
    team_no INT,
    team_name VARCHAR(40) NOT NULL,
    vault_cash INT NOT NULL DEFAULT 0 CHECK (vault_cash >= 0),
    PRIMARY KEY (match_id, team_no),
    FOREIGN KEY (match_id) REFERENCES game_match(match_id)
);

CREATE TABLE IF NOT EXISTS membership (
    match_id INT,
    user_id INT,
    team_no INT,
    joined_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    final_score INT,
    PRIMARY KEY (match_id, user_id),
    FOREIGN KEY (match_id) REFERENCES game_match(match_id),
    FOREIGN KEY (user_id) REFERENCES player(user_id),
    FOREIGN KEY (match_id, team_no) REFERENCES team(match_id, team_no)
);

CREATE TABLE IF NOT EXISTS game_map (
    map_id INT AUTO_INCREMENT,
    map_name VARCHAR(50) NOT NULL UNIQUE,
    project_type VARCHAR(50) NOT NULL,
    opening_test VARCHAR(100) NOT NULL,
    PRIMARY KEY (map_id)
);

CREATE TABLE IF NOT EXISTS game_round (
    match_id INT,
    round_no INT,
    map_id INT NOT NULL,
    ruling_team_no INT,
    phase VARCHAR(30) NOT NULL,
    daily_event VARCHAR(50),
    budget INT NOT NULL CHECK (budget > 0),
    outcome VARCHAR(20),
    PRIMARY KEY (match_id, round_no),
    UNIQUE (match_id, map_id),
    FOREIGN KEY (match_id) REFERENCES game_match(match_id),
    FOREIGN KEY (map_id) REFERENCES game_map(map_id),
    FOREIGN KEY (match_id, ruling_team_no) REFERENCES team(match_id, team_no),
    CHECK (round_no BETWEEN 1 AND 6)
);

CREATE TABLE IF NOT EXISTS game_role (
    role_id INT AUTO_INCREMENT,
    role_name VARCHAR(40) NOT NULL UNIQUE,
    role_type VARCHAR(30) NOT NULL,
    special_power VARCHAR(100) NOT NULL,
    PRIMARY KEY (role_id)
);

CREATE TABLE IF NOT EXISTS participation (
    match_id INT,
    round_no INT,
    user_id INT,
    role_id INT NOT NULL,
    pocket_cash INT NOT NULL DEFAULT 0 CHECK (pocket_cash >= 0),
    hidden_cash INT NOT NULL DEFAULT 0 CHECK (hidden_cash >= 0),
    suspicion INT NOT NULL DEFAULT 0 CHECK (suspicion BETWEEN 0 AND 100),
    photos_left INT NOT NULL DEFAULT 3 CHECK (photos_left >= 0),
    stars INT NOT NULL DEFAULT 0,
    PRIMARY KEY (match_id, round_no, user_id),
    FOREIGN KEY (match_id, round_no) REFERENCES game_round(match_id, round_no),
    FOREIGN KEY (match_id, user_id) REFERENCES membership(match_id, user_id),
    FOREIGN KEY (role_id) REFERENCES game_role(role_id)
);

CREATE TABLE IF NOT EXISTS bid (
    match_id INT,
    round_no INT,
    bidder_id INT,
    price INT NOT NULL CHECK (price > 0),
    promised_quality VARCHAR(10) NOT NULL CHECK (promised_quality IN ('Steel','Mixed','Budget')),
    envelope INT NOT NULL DEFAULT 0 CHECK (envelope >= 0),
    sample_result VARCHAR(20),
    PRIMARY KEY (match_id, round_no, bidder_id),
    FOREIGN KEY (match_id, round_no, bidder_id) REFERENCES participation(match_id, round_no, user_id)
);

CREATE TABLE IF NOT EXISTS project_section (
    match_id INT,
    round_no INT,
    section_name VARCHAR(40),
    bidder_id INT,
    build_stage VARCHAR(25) NOT NULL,
    PRIMARY KEY (match_id, round_no, section_name),
    FOREIGN KEY (match_id, round_no) REFERENCES game_round(match_id, round_no),
    FOREIGN KEY (match_id, round_no, bidder_id) REFERENCES bid(match_id, round_no, bidder_id)
);

CREATE TABLE IF NOT EXISTS game_action (
    action_id INT AUTO_INCREMENT,
    match_id INT NOT NULL,
    round_no INT NOT NULL,
    initiator_id INT NOT NULL,
    target_id INT,
    action_type VARCHAR(40) NOT NULL,
    amount INT NOT NULL DEFAULT 0,
    success BOOLEAN NOT NULL,
    suspicion_delta INT NOT NULL DEFAULT 0,
    action_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (action_id),
    FOREIGN KEY (match_id, round_no, initiator_id) REFERENCES participation(match_id, round_no, user_id),
    FOREIGN KEY (match_id, round_no, target_id) REFERENCES participation(match_id, round_no, user_id)
);

-- Seed the 8 planned maps (idempotent via INSERT IGNORE)
INSERT IGNORE INTO game_map (map_id, map_name, project_type, opening_test) VALUES
(1,'River Village','Bridge','Truck and wedding procession'),
(2,'City Junction','Road and flyover','Bus convoy'),
(3,'District Hospital','Hospital wing','Ambulance arrivals and bed test'),
(4,'Town School','Classrooms and exam hall','Earthquake drill'),
(5,'Riverbank','Flood embankment','Flood wave'),
(6,'Downtown','Mega Tower','Helicopter landing'),
(7,'Ferry Market','Passenger pier','Market crowd boards a ferry'),
(8,'Waterworks','Water tower','Open all the taps');

-- Seed the 10 documented SQL roles from Docs/Database/02_catalog.sql (idempotent)
INSERT IGNORE INTO game_role (role_id, role_name, role_type, special_power) VALUES
(1,'Politician','Government','Form a Committee'),
(2,'Contractor','Construction','Hire Labour'),
(3,'Supplier','Construction','Fake Label'),
(4,'Inspector','Government','Surprise Check'),
(5,'Journalist','Press','Zoom Camera'),
(6,'Foreman','Construction','Submit team bid'),
(7,'Runner','Construction','Carry two items'),
(8,'Lookout','Construction','Zoom Camera'),
(9,'Press Secretary','Government','Discount photo buyback'),
(10,'Clerk','Government','Extra cost bill');
