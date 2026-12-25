EXPLAIN FORMAT=TREE
SELECT *
FROM solution_c.bookings
WHERE user_id = 12345
ORDER BY created_at DESC
LIMIT 20;
