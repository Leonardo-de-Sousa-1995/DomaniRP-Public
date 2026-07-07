CREATE TABLE IF NOT EXISTS domani_staff_calls_qbox (
    id INT AUTO_INCREMENT PRIMARY KEY,
    requester_source INT DEFAULT NULL,
    requester_citizenid VARCHAR(64) DEFAULT '',
    requester_name VARCHAR(128) DEFAULT '',
    staff_source INT DEFAULT NULL,
    staff_citizenid VARCHAR(64) DEFAULT '',
    staff_name VARCHAR(128) DEFAULT '',
    message TEXT NOT NULL,
    status VARCHAR(24) NOT NULL DEFAULT 'open',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    accepted_at DATETIME DEFAULT NULL,
    finished_at DATETIME DEFAULT NULL,
    INDEX idx_status (status),
    INDEX idx_staff (staff_citizenid),
    INDEX idx_requester (requester_citizenid)
);

CREATE TABLE IF NOT EXISTS domani_staff_call_reviews_qbox (
    id INT AUTO_INCREMENT PRIMARY KEY,
    call_id INT NOT NULL,
    requester_citizenid VARCHAR(64) DEFAULT '',
    staff_citizenid VARCHAR(64) DEFAULT '',
    staff_score INT NOT NULL,
    city_score INT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_call (call_id),
    INDEX idx_staff (staff_citizenid)
);

CREATE TABLE IF NOT EXISTS qbx_dashboard_player_sessions (
    citizenid VARCHAR(64) NOT NULL PRIMARY KEY,
    name VARCHAR(128) DEFAULT '',
    discord VARCHAR(64) DEFAULT '',
    total_seconds INT NOT NULL DEFAULT 0,
    last_login_1 DATETIME NULL,
    last_login_2 DATETIME NULL,
    last_login_3 DATETIME NULL
);

CREATE TABLE IF NOT EXISTS domani_dashboard_snapshots (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    snapshot_type ENUM('city', 'org') NOT NULL,
    org_type VARCHAR(8) DEFAULT NULL,
    org_key VARCHAR(64) DEFAULT NULL,
    org_label VARCHAR(128) DEFAULT NULL,
    metrics_json JSON NOT NULL,
    recorded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_type_recorded (snapshot_type, recorded_at),
    INDEX idx_org_recorded (snapshot_type, org_type, org_key, recorded_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
