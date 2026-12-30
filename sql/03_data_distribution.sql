USE query_processing_lab;

-- =========================================================
-- 1. Verify total number of records
-- =========================================================

SELECT COUNT(*) AS total_orders
FROM query_lab_orders;


-- =========================================================
-- 2. Analyze order status distribution
-- =========================================================

SELECT
    order_status,
    COUNT(*) AS total_records
FROM query_lab_orders
GROUP BY order_status
ORDER BY total_records ASC;


-- =========================================================
-- 3. Calculate percentage distribution
-- =========================================================

SELECT
    order_status,
    COUNT(*) AS total_records,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM query_lab_orders),
        2
    ) AS percentage_distribution
FROM query_lab_orders
GROUP BY order_status
ORDER BY total_records ASC;


-- =========================================================
-- 4. Verify unique customers
-- =========================================================

SELECT
    COUNT(DISTINCT customer_id) AS unique_customers
FROM query_lab_orders;


-- =========================================================
-- 5. Check for NULL values
-- =========================================================

SELECT
    SUM(customer_id IS NULL) AS null_customer_ids,
    SUM(order_status IS NULL) AS null_order_status,
    SUM(order_date IS NULL) AS null_order_dates,
    SUM(order_value IS NULL) AS null_order_values
FROM query_lab_orders;


-- =========================================================
-- 6. Check order value distribution
-- =========================================================

SELECT
    MIN(order_value) AS minimum_order_value,
    MAX(order_value) AS maximum_order_value,
    ROUND(AVG(order_value), 2) AS average_order_value,
    ROUND(SUM(order_value), 2) AS total_order_value
FROM query_lab_orders;


-- =========================================================
-- 7. Check date range
-- =========================================================

SELECT
    MIN(order_date) AS earliest_order,
    MAX(order_date) AS latest_order
FROM query_lab_orders;


-- =========================================================
-- 8. Inspect sample records
-- =========================================================

SELECT
    order_id,
    customer_id,
    order_status,
    order_date,
    order_value
FROM query_lab_orders
ORDER BY order_id
LIMIT 10;