SHOW TABLES IN solution_c;
SHOW INDEX FROM solution_c.bookings;
SHOW INDEX FROM solution_c.payment_transactions;

SELECT COUNT(*) AS bookings_cnt FROM solution_c.bookings;
SELECT COUNT(*) AS txns_cnt FROM solution_c.payment_transactions;
