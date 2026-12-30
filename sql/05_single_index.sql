USE query_processing_lab;

-- =========================================================
-- EXPERIMENT B: SINGLE-COLUMN INDEX
-- =========================================================


-- 1. Inspect existing indexes

SHOW INDEX FROM query_lab_orders;


-- =========================================================
-- 2. Reset experimental indexes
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
-- 3. Create single-column index
-- =========================================================

CREATE INDEX idx_order_status
ON query_lab_orders(order_status);


-- =========================================================
-- 4. Refresh optimizer statistics
-- =========================================================

ANALYZE TABLE query_lab_orders;


-- =========================================================
-- 5. Verify index creation
-- =========================================================

SHOW INDEX FROM query_lab_orders;


-- =========================================================
-- 6. Traditional execution plan
-- =========================================================

EXPLAIN
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- 7. Tree-based execution plan
-- =========================================================

EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- 8. Actual execution plan
-- =========================================================

EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- 9. Execute actual query
-- =========================================================

SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- 10. Verify result count
-- =========================================================

SELECT COUNT(*) AS matching_records
FROM query_lab_orders
WHERE order_status = 'returned';


-- =========================================================
-- Expected observation from recorded experiment
-- =========================================================

-- Index used: idx_order_status
-- Access type: ref
-- Execution strategy: Index lookup
-- Estimated matching rows: 1000
-- Actual matching rows: 1000
-- Optimizer cost: 350
-- Iterator completion time: 4.5 ms
-- Average Python client time: 16.98 ms
-- Covering index: No