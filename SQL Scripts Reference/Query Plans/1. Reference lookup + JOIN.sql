EXPLAIN FORMAT=TREE
SELECT b.*, pt.gateway_txn_ref, pt.status AS payment_status
FROM solution_c.payment_transactions pt
JOIN solution_c.bookings b ON b.booking_id = pt.booking_id
WHERE pt.gateway_txn_ref = 'TXN-000000450000';
