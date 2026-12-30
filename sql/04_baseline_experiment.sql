USE query_processing_lab;

-- =========================================================
-- EXPERIMENT A: BASELINE EXECUTION
-- No secondary indexes
-- =========================================================


-- 1. Inspect existing indexes

SHOW INDEX FROM query_lab_orders;


-- =========================================================
-- 2. Remove experimental indexes if they already exist
-- =========================================================

DROP PROCEDURE IF EXISTS reset_experimental_indexes;

DELIMITER //

CREATE PROCEDURE reset_experimental_indexes()
BEGIN

    IF EXISTS (
        SELECT 1
        FROM information_schema.statistics
        WHERE table_schema = DATABASE()
          AND table_name = 'query_lab_orders'
          AND index_name = 'idx_order_status'
    ) THEN

        DROP INDEX idx_order_status
        ON query_lab_orders;

    END IF;

    IF EXISTS (
        SELECT 1
        FROM information_schema.statistics
        WHERE table_schema = DATABASE()
          AND table_name = 'query_lab_orders'
          AND index_name = 'idx_status_customer'
    ) THEN

        DROP INDEX idx_status_customer
        ON query_lab_orders;

    END IF;

END //

DELIMITER ;

CALL reset_experimental_indexes();

DROP PROCEDURE reset_experimental_indexes;


-- =========================================================
-- 3. Refresh table statistics
-- =========================================================

ANALYZE TABLE query_lab_orders;


-- =========================================================
-- 4. Confirm baseline configuration
-- Only PRIMARY index should remain from this experiment
-- =========================================================

SHOW INDEX FROM query_lab_orders;


-- =========================================================
-- 5. Traditional EXPLAIN
-- =========================================================

EXPLAIN
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- 6. Tree-based execution plan
-- =========================================================

EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- 7. Actual execution analysis
-- =========================================================

EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- 8. Execute the actual query
-- =========================================================

SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- 9. Verify matching record count
-- =========================================================

SELECT COUNT(*) AS matching_records
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- Expected observation from recorded experiment
-- =========================================================

-- Access type: ALL
-- Execution strategy: Table scan followed by filtering
-- Estimated matching rows: 9539
-- Actual matching rows: 1000
-- Actual scanned rows: 100000
-- Optimizer cost: 9643
-- Iterator completion time: 107 ms
-- Average Python client time: 84.24 ms