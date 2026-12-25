# Hotel Booking System Design & Database Migration POC (MySQL → SQL Server)

A technical repository covering a database-agnostic hotel booking architecture and an empirical MySQL 8 / InnoDB proof-of-concept comparing flat vs. normalized storage at 32M-row scale to guide a migration to SQL Server.



---

## Hotel Booking System Design 

### 1. Scope & Guarantees
* **In-scope:** Hotel booking flow (inventory reservation, `PENDING_PAYMENT`, payment confirmation, asynchronous email) and authenticated, filtered, paginated booking history.
* **Key guarantees:** Zero double-booking under concurrency, idempotent payment callbacks, and durable notifications.

### 2. High-Level Architecture
```mermaid
flowchart LR
    Client[Web / Mobile Client] --> GW[API Gateway / Auth]
    GW --> BS[Booking Service]
    BS --> Cache[(Lock & Cache Store)]
    BS --> DB[(Primary Relational DB)]
    BS --> Outbox[(Outbox / Event Queue)]
    Outbox --> PayW[Payment Webhook Worker]
    Outbox --> MailW[Email Notification Worker]
    PayW --> DB
    PayW --> Cache
```

### 3. Booking Lifecycle & Edge Cases
* **States:** `INITIATED` → `PENDING_PAYMENT` (with TTL lock) → `CONFIRMED` | `EXPIRED` | `PAYMENT_FAILED` | `CANCELLED`.
* **Timeouts:** An expiry worker releases temporary holds and moves unpaid `PENDING_PAYMENT` records to `EXPIRED`.
* **Late callbacks:** Reconcile against current booking state; if already `EXPIRED`, route to refund/compensation instead of confirming silently.
* **Idempotency:** Deduplicate payment webhooks by gateway transaction reference, and support `Idempotency-Key` on booking creation.

### 4. Concurrency & Consistency
* **Inventory locking:** Reserve capacity inside a database transaction (pessimistic or conditional locking as source of truth), optionally backed by a short-TTL distributed lock for burst absorption.
* **Transactional outbox:** Write state transitions and notification events in the same transaction so broker or mail outages do not drop confirmations.

### 5. Core Endpoints & Read Path
* `POST /bookings/hotels` — Validates input, locks inventory, creates `PENDING_PAYMENT`, returns `201 Created` with `bookingId`.
* `POST /webhooks/payments` — Verifies signature, deduplicates transaction, transitions to `CONFIRMED`, emits outbox event.
* `GET /bookings/history` — Scoped to the authenticated user with filters, default pagination, and descending chronological order.

### 6. Open Design Decisions
* **Lock TTL:** Target window (e.g., 10–15 minutes) for `PENDING_PAYMENT`.
* **Delayed webhook UX:** Polling vs. status-check flows.
* **Data retention:** Archival cutoff for moving older rows out of hot tables.

---

## Schema Benchmark: Flat (Solution A) vs. Normalized (Solution C)

### Snapshot Comparison

| Metric | Flat Schema (Solution A) | Normalized Schema (Solution C) |
| :--- | :--- | :--- |
| **Rows** | `bookings_poc`: 32,000,000 | `bookings`: 32,000,000 / `payment_transactions`: 8,000,000 (partial load) |
| **Data Size** | ~3.70 GB | `bookings`: 1.88 GB / `payment_transactions`: 1.68 GB (Total: 3.56 GB) |
| **Index Size** | ~3.40 GB | `bookings`: 0.00 GB (no secondary indexes) / `payment_transactions`: 2.27 GB |
| **Total Footprint** | ~7.10 GB | 5.83 GB (current snapshot) |
| **Write / Index Overhead** | Index build ~1,175s; fast post-index reads | Bulk `INSERT ... SELECT` hit `Error 2013` timeout at 1800s (FK & index maintenance bottleneck) |
| **Ref Lookup + JOIN** | ~0.000s (post-index) | `Nested loop inner join` (`cost=2.2`, `rows=1`) |
| **User History (LIMIT 20)** | ~0.000s (post-index) | `Limit: 20 row(s)` (`cost=3.31e+6`) — missing composite index on `(user_id, created_at DESC)` |


### SQL Server Migration Recommendations
1. Retain logical separation (`bookings` + `payment_transactions`) and add a composite index on `(user_id, created_at DESC)` (with `INCLUDE` columns as needed) for history queries.
2. Run backfills in bounded batches with controlled timeouts, watch transaction log growth, and defer secondary indexes until after initial loads where feasible.
3. Plan partitioning or archiving before multi-tens-of-millions growth to keep index maintenance predictable.

---

## SQL Scripts Reference

* **Schema Placeholder:** [`SQL Scripts Reference/Schema Placeholder.sql`](SQL%20Scripts%20Reference/Schema%20Placeholder.sql) — Reconstructed `solution_a` and `solution_c` DDL baseline (`solution_b` excluded).
* **Counts & Index Inspection:** [`SQL Scripts Reference/Counts & Index Inspection.sql`](SQL%20Scripts%20Reference/Counts%20%26%20Index%20Inspection.sql) — Table listing, index inspection, and row counts.
* **Statistics & Storage Breakdown:** [`SQL Scripts Reference/Statistics & Storage Breakdown.sql`](SQL%20Scripts%20Reference/Statistics%20%26%20Storage%20Breakdown.sql) — `ANALYZE TABLE` and `information_schema.tables` size breakdown in GB.
* **Query Plans:**
  * [`SQL Scripts Reference/Query Plans/Reference lookup + JOIN.sql`](SQL%20Scripts%20Reference/Query%20Plans/Reference%20lookup%20%2B%20JOIN.sql) — `EXPLAIN FORMAT=TREE` for payment reference lookup and join.
  * [`SQL Scripts Reference/Query Plans/User booking history.sql`](SQL%20Scripts%20Reference/Query%20Plans/User%20booking%20history.sql) — `EXPLAIN FORMAT=TREE` for user history without a composite index on `(user_id, created_at DESC)`.
* **Bounded Batch Insert Template:** [`SQL Scripts Reference/Bounded Batch Insert Template.sql`](SQL%20Scripts%20Reference/Bounded%20Batch%20Insert%20Template.sql) — Chunked backfill template to mitigate `Error 2013` timeouts.
* **Cleanup Commands:** [`SQL Scripts Reference/Cleanup Commands.sql`](SQL%20Scripts%20Reference/Cleanup%20Commands.sql) — `DROP DATABASE IF EXISTS` statements run after benchmarking.
