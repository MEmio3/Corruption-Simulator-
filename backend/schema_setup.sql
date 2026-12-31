-- =============================================================================
-- File: backend/schema_setup.sql
-- Project: Corruption Simulator: Village Edition (CSE370 Database Systems)
-- Stack: MySQL 8.x ONLY (accessed via raw mysql-connector-python, STRICTLY NO ORM)
-- Purpose:
--   Creates the exact 11 core 3NF relational tables (matching
--   docs/schemas/relational_schema_3nf.png) plus 3 auth, moderation &
--   notification support tables, and seeds the 5 canonical village roles.
-- Note:
--   Safe to run multiple times (CREATE DATABASE/TABLE IF NOT EXISTS + INSERT IGNORE).
--   Database internals are NEVER displayed inside the Godot 3D game UI.
-- =============================================================================

CREATE DATABASE IF NOT EXISTS corruption_simulator
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE corruption_simulator;

-- -----------------------------------------------------------------------------
-- 1. USER: Master account table (Disjoint superclass for ADMIN and PLAYER)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS USER (
    user_id           INT AUTO_INCREMENT PRIMARY KEY,
    email             VARCHAR(150) NOT NULL UNIQUE,
    username          VARCHAR(60)  NOT NULL UNIQUE,
    password_hash     VARCHAR(255) NOT NULL,
    is_email_verified BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 2. ADMIN: Staff subclass for the Standalone Web Admin Console ONLY (/admin)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ADMIN (
    user_id     INT         PRIMARY KEY,
    admin_level VARCHAR(20) NOT NULL CHECK (admin_level IN ('MODERATOR', 'GAME_ADMIN', 'SUPER_ADMIN')),
    FOREIGN KEY (user_id) REFERENCES USER(user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 3. PLAYER: Player subclass for users who join game rooms and matches
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS PLAYER (
    user_id      INT         PRIMARY KEY,
    display_name VARCHAR(60) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES USER(user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 4. ROLE: Catalog of the 5 playable Village Edition roles (Admin-extensible)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ROLE (
    role_id       INT AUTO_INCREMENT PRIMARY KEY,
    role_name     VARCHAR(50)  NOT NULL UNIQUE,
    type          VARCHAR(30)  NOT NULL,
    special_power VARCHAR(150) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 5. GAME_MATCH: Master record for each 15-minute single-village match
--    mode: PRIVATE_ROOM (friends via join_code) or PUBLIC_RANDOM (matchmaking)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS GAME_MATCH (
    match_id       INT AUTO_INCREMENT PRIMARY KEY,
    join_code      VARCHAR(10) NOT NULL UNIQUE,
    mode           VARCHAR(20) NOT NULL CHECK (mode IN ('PRIVATE_ROOM', 'PUBLIC_RANDOM')),
    status         VARCHAR(20) NOT NULL CHECK (status IN ('LOBBY', 'IN_PROGRESS', 'FINISHED', 'ABORTED')),
    treasury_total BIGINT      NOT NULL DEFAULT 158000,
    started_at     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 6. TEAM: Weak entity dividing each 5-player village into 2 opposing sides
--    team_no = 1 -> Corruption Syndicate (Politician, Contractor, Wholesaler)
--    team_no = 2 -> Village Authorities (Police Officer & Press Reporter)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS TEAM (
    match_id   INT         NOT NULL,
    team_no    INT         NOT NULL,
    team_name  VARCHAR(60) NOT NULL,
    vault_cash BIGINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (match_id, team_no),
    FOREIGN KEY (match_id) REFERENCES GAME_MATCH(match_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 7. PROJECT: Public works contract & budget per cycle (extracted for 3NF)
--    Cycle 1 = Village Bridge B05, Cycle 2 = Arterial Road, Cycle 3 = Clinic B18
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS PROJECT (
    project_id   INT AUTO_INCREMENT PRIMARY KEY,
    project_type VARCHAR(60) NOT NULL,
    map_name     VARCHAR(60) NOT NULL DEFAULT 'Village_Map_corruption',
    budget       BIGINT      NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 8. ROUND: Weak entity tracking the 3 escalating 4:30 Quota Cycles per match
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ROUND (
    match_id    INT         NOT NULL,
    round_no    INT         NOT NULL CHECK (round_no BETWEEN 1 AND 3),
    project_id  INT         NOT NULL,
    phase       VARCHAR(25) NOT NULL,
    daily_event VARCHAR(60),
    outcome     VARCHAR(80),
    PRIMARY KEY (match_id, round_no),
    FOREIGN KEY (match_id)   REFERENCES GAME_MATCH(match_id) ON DELETE CASCADE,
    FOREIGN KEY (project_id) REFERENCES PROJECT(project_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 9. JOINS: Player membership in a match + final rank and score at 15:00
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS JOINS (
    user_id     INT       NOT NULL,
    match_id    INT       NOT NULL,
    team_no     INT       NOT NULL,
    final_score BIGINT    NOT NULL DEFAULT 0,
    final_rank  INT       NOT NULL DEFAULT 0,
    joined_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, match_id),
    FOREIGN KEY (user_id)           REFERENCES PLAYER(user_id) ON DELETE CASCADE,
    FOREIGN KEY (match_id, team_no) REFERENCES TEAM(match_id, team_no) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 10. PLAYS: Per-cycle snapshot of each player's role, cash, heat & evidence
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS PLAYS (
    user_id      INT           NOT NULL,
    match_id     INT           NOT NULL,
    round_no     INT           NOT NULL,
    role_id      INT           NOT NULL,
    pocket_cash  BIGINT        NOT NULL DEFAULT 0,
    hidden_cash  BIGINT        NOT NULL DEFAULT 0,
    heat         DECIMAL(5,2)  NOT NULL DEFAULT 0.00,
    expose_meter DECIMAL(5,2)  NOT NULL DEFAULT 0.00,
    PRIMARY KEY (user_id, match_id, round_no),
    FOREIGN KEY (user_id)            REFERENCES PLAYER(user_id) ON DELETE CASCADE,
    FOREIGN KEY (match_id, round_no) REFERENCES ROUND(match_id, round_no) ON DELETE CASCADE,
    FOREIGN KEY (role_id)            REFERENCES ROLE(role_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 11. ACTS: Immutable audit ledger of every skim, scam, trade, bribe & arrest
--     Note: For solo/NPC actions (e.g. Magnet scam, NPC Chanda), target_id = initiator_id.
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ACTS (
    act_id       INT AUTO_INCREMENT PRIMARY KEY,
    initiator_id INT          NOT NULL,
    target_id    INT          NOT NULL,
    match_id     INT          NOT NULL,
    round_no     INT          NOT NULL,
    action_type  VARCHAR(60)  NOT NULL,
    amount       BIGINT       NOT NULL DEFAULT 0,
    success      BOOLEAN      NOT NULL DEFAULT TRUE,
    heat_delta   DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (initiator_id)       REFERENCES PLAYER(user_id),
    FOREIGN KEY (target_id)          REFERENCES PLAYER(user_id),
    FOREIGN KEY (match_id, round_no) REFERENCES ROUND(match_id, round_no) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 12. EMAIL_OTP_VERIFICATION: Support table for 6-digit signup & reset OTPs
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS EMAIL_OTP_VERIFICATION (
    otp_id            INT AUTO_INCREMENT PRIMARY KEY,
    email             VARCHAR(150) NOT NULL,
    purpose           VARCHAR(30)  NOT NULL CHECK (purpose IN ('SIGNUP_VERIFY', 'PASSWORD_RESET')),
    pending_username  VARCHAR(60),
    pending_pass_hash VARCHAR(255),
    otp_code          VARCHAR(6)   NOT NULL,
    attempt_count     INT          NOT NULL DEFAULT 0,
    expires_at        TIMESTAMP    NOT NULL,
    is_used           BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 13. PLAYER_MODERATION: Support table for Web Admin Warn / Ban / Unban history
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS PLAYER_MODERATION (
    moderation_id  INT AUTO_INCREMENT PRIMARY KEY,
    target_user_id INT          NOT NULL,
    admin_user_id  INT          NOT NULL,
    account_status VARCHAR(20)  NOT NULL CHECK (account_status IN ('Active', 'Warned', 'Banned')),
    action_reason  VARCHAR(220) NOT NULL DEFAULT '',
    updated_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (target_user_id) REFERENCES PLAYER(user_id) ON DELETE CASCADE,
    FOREIGN KEY (admin_user_id)  REFERENCES ADMIN(user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 14. NOTIFICATION: Support table for match alerts, busts & staff notices
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS NOTIFICATION (
    notification_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id         INT          NOT NULL,
    title_text      VARCHAR(80)  NOT NULL,
    message_text    VARCHAR(240) NOT NULL,
    is_read         BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES USER(user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- Initial Seed Data: The 5 Canonical Village Edition Roles
-- -----------------------------------------------------------------------------
INSERT IGNORE INTO ROLE (role_name, type, special_power) VALUES
('Politician (Chairman)',     'Syndicate', '20s Ministry bKash Skim, B02 Fake Vouchers, B16 Bazaar Tax, B04 Heat-Wipe Rally & Dalal Ping'),
('Construction Worker',       'Syndicate', 'Unspent Work Fund Profit, 4-Stage Modular Bridge/Road/Clinic, Middleman Bamboo & 6s Cart Tarp'),
('Wholesaler',                'Syndicate', 'Haat Magnet Scam, Contractor Bamboo Rotation, Shop Buyouts (Starves Police Chanda) & [T] Leak Snap'),
('Police Officer (Thana OC)', 'Authority', 'Personal Quota, NPC Chanda, Heat>=40 Arrest & Thana Jail, Gush Bribes & 10s Service Pistol Chase'),
('News Reporter',             'Authority', 'Red-Outlined Photo Snap, Paid 500 BDT Ferry, Breaking News Heat Spikes & 2x Police Double-Bust');
