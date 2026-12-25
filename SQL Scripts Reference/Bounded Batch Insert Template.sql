SET @max_id = (SELECT COALESCE(MAX(transaction_id), 0) FROM solution_c.payment_transactions);

INSERT INTO solution_c.payment_transactions (booking_id, gateway_txn_ref, status, created_at)
SELECT
    booking_id,
    LEFT(CONCAT(gateway_txn_ref, '-B-', transaction_id), 64),
    status,
    created_at
FROM solution_c.payment_transactions
WHERE transaction_id <= @max_id
ORDER BY transaction_id
LIMIT 3000000;
