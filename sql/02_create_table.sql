USE query_processing_lab;

DROP TABLE IF EXISTS query_lab_orders;

CREATE TABLE query_lab_orders (
    order_id BIGINT PRIMARY KEY,
    customer_id BIGINT NOT NULL,
    order_status VARCHAR(30) NOT NULL,
    order_date DATETIME NOT NULL,
    order_value DECIMAL(12, 2) NOT NULL
) ENGINE = InnoDB;