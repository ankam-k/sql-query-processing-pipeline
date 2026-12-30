USE query_processing_lab;

-- =========================================================
-- AGGREGATION AND ANALYTICAL EXECUTION PLANS
-- =========================================================


-- 1. Inspect available indexes
-- =========================================================

SHOW INDEX FROM query_lab_orders;


-- =========================================================
-- 2. Refresh table statistics
-- =========================================================

ANALYZE TABLE query_lab_orders;


-- =========================================================
-- EXPERIMENT A: SIMPLE AGGREGATION
-- =========================================================

-- Logical operation:
-- Count the total number of records.

EXPLAIN FORMAT=TREE
SELECT COUNT(*) AS total_orders
FROM query_lab_orders;


EXPLAIN ANALYZE
SELECT COUNT(*) AS total_orders
FROM query_lab_orders;


SELECT COUNT(*) AS total_orders
FROM query_lab_orders;


-- =========================================================
-- EXPERIMENT B: GROUP BY
-- =========================================================

-- Logical operations:
-- 1. Read records
-- 2. Group records by order_status
-- 3. Count records in each group
-- 4. Return aggregated results

EXPLAIN FORMAT=TREE
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status;


EXPLAIN ANALYZE
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status;


SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status;


-- =========================================================
-- EXPERIMENT C: FILTER BEFORE AGGREGATION
-- WHERE + COUNT
-- =========================================================

-- Logical operations:
-- 1. Read records
-- 2. Apply filtering condition
-- 3. Aggregate matching records

EXPLAIN FORMAT=TREE
SELECT COUNT(*) AS returned_orders
FROM query_lab_orders
WHERE order_status = 'returned';


EXPLAIN ANALYZE
SELECT COUNT(*) AS returned_orders
FROM query_lab_orders
WHERE order_status = 'returned';


SELECT COUNT(*) AS returned_orders
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- EXPERIMENT D: GROUP BY WITH HAVING
-- =========================================================

-- WHERE filters individual records.
-- HAVING filters aggregated groups.

EXPLAIN FORMAT=TREE
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status
HAVING COUNT(*) > 5000;


EXPLAIN ANALYZE
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status
HAVING COUNT(*) > 5000;


SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status
HAVING COUNT(*) > 5000;


-- Expected groups:
-- cancelled
-- pending
-- delivered


-- =========================================================
-- EXPERIMENT E: GROUP BY WITH ORDER BY
-- =========================================================

-- Observe how MySQL performs aggregation
-- followed by result ordering.

EXPLAIN FORMAT=TREE
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status
ORDER BY total_orders DESC;


EXPLAIN ANALYZE
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status
ORDER BY total_orders DESC;


SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status
ORDER BY total_orders DESC;


-- =========================================================
-- EXPERIMENT F: MULTIPLE AGGREGATE FUNCTIONS
-- =========================================================

-- Observe aggregation involving:
-- COUNT
-- SUM
-- AVG
-- MIN
-- MAX

EXPLAIN FORMAT=TREE
SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(SUM(order_value), 2) AS total_revenue,
    ROUND(AVG(order_value), 2) AS average_order_value,
    MIN(order_value) AS minimum_order_value,
    MAX(order_value) AS maximum_order_value
FROM query_lab_orders
GROUP BY order_status;


EXPLAIN ANALYZE
SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(SUM(order_value), 2) AS total_revenue,
    ROUND(AVG(order_value), 2) AS average_order_value,
    MIN(order_value) AS minimum_order_value,
    MAX(order_value) AS maximum_order_value
FROM query_lab_orders
GROUP BY order_status;


SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(SUM(order_value), 2) AS total_revenue,
    ROUND(AVG(order_value), 2) AS average_order_value,
    MIN(order_value) AS minimum_order_value,
    MAX(order_value) AS maximum_order_value
FROM query_lab_orders
GROUP BY order_status;


-- =========================================================
-- EXPERIMENT G: DISTINCT CUSTOMER AGGREGATION
-- =========================================================

-- COUNT(DISTINCT) counts unique customers
-- within each order status.

EXPLAIN FORMAT=TREE
SELECT
    order_status,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM query_lab_orders
GROUP BY order_status;


EXPLAIN ANALYZE
SELECT
    order_status,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM query_lab_orders
GROUP BY order_status;


SELECT
    order_status,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM query_lab_orders
GROUP BY order_status;


-- =========================================================
-- EXPERIMENT H: DATE-BASED AGGREGATION
-- =========================================================

-- Analyze monthly order distribution.

EXPLAIN FORMAT=TREE
SELECT
    YEAR(order_date) AS order_year,
    MONTH(order_date) AS order_month,
    COUNT(*) AS total_orders,
    ROUND(SUM(order_value), 2) AS total_order_value
FROM query_lab_orders
GROUP BY
    YEAR(order_date),
    MONTH(order_date)
ORDER BY
    order_year,
    order_month;


EXPLAIN ANALYZE
SELECT
    YEAR(order_date) AS order_year,
    MONTH(order_date) AS order_month,
    COUNT(*) AS total_orders,
    ROUND(SUM(order_value), 2) AS total_order_value
FROM query_lab_orders
GROUP BY
    YEAR(order_date),
    MONTH(order_date)
ORDER BY
    order_year,
    order_month;


SELECT
    YEAR(order_date) AS order_year,
    MONTH(order_date) AS order_month,
    COUNT(*) AS total_orders,
    ROUND(SUM(order_value), 2) AS total_order_value
FROM query_lab_orders
GROUP BY
    YEAR(order_date),
    MONTH(order_date)
ORDER BY
    order_year,
    order_month;


-- =========================================================
-- EXPERIMENT I: FILTER + GROUP BY + HAVING + ORDER BY
-- =========================================================

-- Demonstrates multiple logical operations
-- within a single SQL statement.

EXPLAIN FORMAT=TREE
SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(AVG(order_value), 2) AS average_order_value
FROM query_lab_orders
WHERE order_value > 1000
GROUP BY order_status
HAVING COUNT(*) > 100
ORDER BY total_orders DESC;


EXPLAIN ANALYZE
SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(AVG(order_value), 2) AS average_order_value
FROM query_lab_orders
WHERE order_value > 1000
GROUP BY order_status
HAVING COUNT(*) > 100
ORDER BY total_orders DESC;


SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(AVG(order_value), 2) AS average_order_value
FROM query_lab_orders
WHERE order_value > 1000
GROUP BY order_status
HAVING COUNT(*) > 100
ORDER BY total_orders DESC;


-- =========================================================
-- EXPERIMENT J: LOGICAL VS PHYSICAL EXECUTION
-- =========================================================

-- Simplified logical processing order:
--
-- FROM
--   -> WHERE
--   -> GROUP BY
--   -> HAVING
--   -> SELECT
--   -> ORDER BY
--
-- MySQL may transform this into a different physical
-- execution strategy while preserving query semantics.

EXPLAIN
SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(AVG(order_value), 2) AS average_order_value
FROM query_lab_orders
WHERE order_value > 1000
GROUP BY order_status
HAVING COUNT(*) > 100
ORDER BY total_orders DESC;


-- =========================================================
-- OBSERVATIONS TO INVESTIGATE
-- =========================================================

-- 1. Table scan versus index scan.
-- 2. Index lookup versus covering index lookup.
-- 3. Aggregation iterator.
-- 4. Grouping operations.
-- 5. Sorting operations.
-- 6. Estimated rows versus actual rows.
-- 7. Estimated optimizer cost.
-- 8. Iterator execution time.
-- 9. Number of loops.
-- 10. Effect of available indexes.
--
-- The actual physical operations depend on the
-- optimizer, statistics and available indexes.