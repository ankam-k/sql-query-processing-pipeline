USE query_processing_lab;

-- =========================================================
-- SELECTIVITY AND CARDINALITY COMPARISON
-- =========================================================


-- 1. Verify total dataset size

SELECT COUNT(*) AS total_records
FROM query_lab_orders;


-- =========================================================
-- 2. Calculate cardinality and selectivity
-- =========================================================

SELECT
    order_status,
    COUNT(*) AS actual_cardinality,

    ROUND(
        COUNT(*) /
        (SELECT COUNT(*) FROM query_lab_orders),
        4
    ) AS selectivity,

    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM query_lab_orders),
        2
    ) AS selectivity_percentage

FROM query_lab_orders
GROUP BY order_status
ORDER BY actual_cardinality ASC;


-- =========================================================
-- 3. Inspect currently available indexes
-- =========================================================

SHOW INDEX FROM query_lab_orders;


-- =========================================================
-- 4. Refresh optimizer statistics
-- =========================================================

ANALYZE TABLE query_lab_orders;


-- =========================================================
-- STATUS A: RETURNED
-- Expected selectivity: 1%
-- =========================================================

SELECT COUNT(*) AS matching_records
FROM query_lab_orders
WHERE order_status = 'returned';

EXPLAIN
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';

EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';

EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- STATUS B: CANCELLED
-- Expected selectivity: 7%
-- =========================================================

SELECT COUNT(*) AS matching_records
FROM query_lab_orders
WHERE order_status = 'cancelled';

EXPLAIN
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'cancelled';

EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'cancelled';

EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'cancelled';


-- =========================================================
-- STATUS C: PENDING
-- Expected selectivity: 12%
-- =========================================================

SELECT COUNT(*) AS matching_records
FROM query_lab_orders
WHERE order_status = 'pending';

EXPLAIN
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'pending';

EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'pending';

EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'pending';


-- =========================================================
-- STATUS D: DELIVERED
-- Expected selectivity: 80%
-- =========================================================

SELECT COUNT(*) AS matching_records
FROM query_lab_orders
WHERE order_status = 'delivered';

EXPLAIN
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'delivered';

EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'delivered';

EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'delivered';


-- =========================================================
-- 5. Compare all statuses in a single logical query
-- =========================================================

SELECT
    order_status,
    COUNT(*) AS total_records,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM query_lab_orders),
        2
    ) AS percentage
FROM query_lab_orders
WHERE order_status IN (
    'returned',
    'cancelled',
    'pending',
    'delivered'
)
GROUP BY order_status
ORDER BY total_records ASC;


-- =========================================================
-- 6. Inspect combined query execution plan
-- =========================================================

EXPLAIN FORMAT=TREE
SELECT
    order_status,
    COUNT(*) AS total_records
FROM query_lab_orders
WHERE order_status IN (
    'returned',
    'cancelled',
    'pending',
    'delivered'
)
GROUP BY order_status;


-- =========================================================
-- Expected observations
-- =========================================================

-- Returned: 1000 records, 1%
-- Cancelled: 7000 records, 7%
-- Pending: 12000 records, 12%
-- Delivered: 80000 records, 80%

-- Lower selectivity means a smaller proportion
-- of the table satisfies the condition.

-- The optimizer may choose different access strategies
-- depending on available indexes and estimated costs.

-- A large result set still requires result processing
-- and client-side fetching even when an index is used.