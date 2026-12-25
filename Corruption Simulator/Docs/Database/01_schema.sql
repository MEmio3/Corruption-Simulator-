-- MySQL 8.4. Run once inside a new, empty database.
CREATE TABLE account (
    user_id INT AUTO_INCREMENT,
    email VARCHAR(150) NOT NULL UNIQUE,
    username VARCHAR(40) NOT NULL UNIQUE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id)
);

CREATE TABLE admin (
    user_id INT,
    admin_level INT NOT NULL,
    PRIMARY KEY (user_id),
    FOREIGN KEY (user_id) REFERENCES account(user_id)
);

CREATE TABLE player (
    user_id INT,
    display_name VARCHAR(40) NOT NULL,
    PRIMARY KEY (user_id),
    FOREIGN KEY (user_id) REFERENCES account(user_id)
);

CREATE TABLE game_match (
    match_id INT AUTO_INCREMENT,
    join_code VARCHAR(10) NOT NULL UNIQUE,
    game_mode VARCHAR(10) NOT NULL CHECK (game_mode IN ('Solo','Duos','Trios','Squads')),
    match_status VARCHAR(20) NOT NULL,
    started_at DATETIME,
    PRIMARY KEY (match_id)
);

-- Team numbers start again in every match.
CREATE TABLE team (
    match_id INT,
    team_no INT,
    team_name VARCHAR(40) NOT NULL,
    vault_cash INT NOT NULL DEFAULT 0 CHECK (vault_cash >= 0),
    PRIMARY KEY (match_id, team_no),
    FOREIGN KEY (match_id) REFERENCES game_match(match_id)
);

-- Leave team_no empty for Solo.
CREATE TABLE membership (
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

CREATE TABLE game_map (
    map_id INT AUTO_INCREMENT,
    map_name VARCHAR(50) NOT NULL UNIQUE,
    project_type VARCHAR(50) NOT NULL,
    opening_test VARCHAR(100) NOT NULL,
    PRIMARY KEY (map_id)
);

CREATE TABLE game_round (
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

CREATE TABLE game_role (
    role_id INT AUTO_INCREMENT,
    role_name VARCHAR(40) NOT NULL UNIQUE,
    role_type VARCHAR(30) NOT NULL,
    special_power VARCHAR(100) NOT NULL,
    PRIMARY KEY (role_id)
);

-- One row for each player in each round.
CREATE TABLE participation (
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

CREATE TABLE bid (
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

-- One whole job in Solo or one row per construction section.
CREATE TABLE project_section (
    match_id INT,
    round_no INT,
    section_name VARCHAR(40),
    bidder_id INT,
    build_stage VARCHAR(25) NOT NULL,
    PRIMARY KEY (match_id, round_no, section_name),
    FOREIGN KEY (match_id, round_no) REFERENCES game_round(match_id, round_no),
    FOREIGN KEY (match_id, round_no, bidder_id) REFERENCES bid(match_id, round_no, bidder_id)
);

-- A player can repeat an action. Hiding cash needs no target.
CREATE TABLE game_action (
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
