-- POC Schema DDL (MySQL 8 / InnoDB)
-- Baseline from yesterday's POC (solution_b excluded as unused in final comparison)

CREATE SCHEMA IF NOT EXISTS solution_a;
CREATE SCHEMA IF NOT EXISTS solution_c;

-- Solution A: Booking-centric (flat)
CREATE TABLE solution_a.bookings_poc (
    booking_id        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id           BIGINT UNSIGNED NOT NULL,
    transaction_ref   VARCHAR(64) NOT NULL,
    status            VARCHAR(20) NOT NULL,
    amount            DECIMAL(12,2) NOT NULL,
    created_at        DATETIME(3) NOT NULL,
    PRIMARY KEY (booking_id)
) ENGINE=InnoDB;

-- Solution C: Normalized Bookings + Payment Ledger
CREATE TABLE solution_c.bookings (
    booking_id        BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id           BIGINT UNSIGNED NOT NULL,
    status            VARCHAR(20) NOT NULL,
    total_amount      DECIMAL(12,2) NOT NULL,
    created_at        DATETIME(3) NOT NULL,
    PRIMARY KEY (booking_id)
) ENGINE=InnoDB;

CREATE TABLE solution_c.payment_transactions (
    transaction_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    booking_id        BIGINT UNSIGNED NOT NULL,
    gateway_txn_ref   VARCHAR(64) NOT NULL,
    status            VARCHAR(20) NOT NULL,
    created_at        DATETIME(3) NOT NULL,
    PRIMARY KEY (transaction_id),
    CONSTRAINT fk_sol_c_txn_booking
        FOREIGN KEY (booking_id) REFERENCES solution_c.bookings(booking_id)
) ENGINE=InnoDB;
