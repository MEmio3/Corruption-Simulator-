-- MySQL 8.4. Run once inside a new, empty database.
CREATE TABLE account (
    user_id INT AUTO_INCREMENT,
    email VARCHAR(150) NOT NULL UNIQUE,
    username VARCHAR(40) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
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


