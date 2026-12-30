# SQL Query Processing Pipeline

An experimental MySQL project that investigates how SQL queries move from textual statements to physical execution and how indexes, cardinality, selectivity, and optimizer estimates influence query execution strategies.

## 1. Project Objective

This project investigates the internal stages of SQL query processing and validates selected database concepts through controlled experiments using MySQL 8.0.

The main objectives are:

- Understand lexical analysis, parsing, and semantic validation.
- Understand query rewriting and logical query plans.
- Study cost-based query optimization.
- Understand cardinality estimation and selectivity.
- Compare table scans and indexed access.
- Investigate single-column and composite indexes.
- Validate covering index behavior.
- Compare estimated and actual execution statistics.
- Investigate aggregation and sorting operators.

## 2. Technology Stack

| Technology | Purpose |
|---|---|
| MySQL 8.0 | Database engine |
| Python | Synthetic data generation |
| MySQL Connector/Python | Database connectivity |
| SQL | Database experiments |
| EXPLAIN | Execution plan inspection |
| EXPLAIN ANALYZE | Actual execution measurement |
| Git and GitHub | Version control |
| Markdown | Technical documentation |

## 3. Query Processing Pipeline

```text
SQL Query
    |
    v
Lexical Analysis
    |
    v
Parsing
    |
    v
Semantic Validation
    |
    v
Query Rewriting
    |
    v
Logical Query Representation
    |
    v
Query Optimizer
    |
    v
Physical Execution Plan
    |
    v
Execution Engine
    |
    v
Storage Engine
    |
    v
Result Set
```

The project documents these stages and experimentally investigates selected physical execution behaviors.

## 4. Experimental Dataset

A synthetic e-commerce order dataset containing 100,000 records was generated using Python.

### Table schema

```sql
CREATE TABLE query_lab_orders (
    order_id BIGINT PRIMARY KEY,
    customer_id BIGINT NOT NULL,
    order_status VARCHAR(30) NOT NULL,
    order_date DATETIME NOT NULL,
    order_value DECIMAL(12, 2) NOT NULL
) ENGINE = InnoDB;
```

### Data distribution

| Order status | Records | Percentage |
|---|---:|---:|
| Delivered | 80,000 | 80% |
| Pending | 12,000 | 12% |
| Cancelled | 7,000 | 7% |
| Returned | 1,000 | 1% |
| **Total** | **100,000** | **100%** |

The intentionally uneven distribution enables experiments involving predicates with different selectivities.

### Data quality verification

- Total records: 100,000
- Unique customers: 19,857
- Missing values in tested columns: 0
- Minimum order value: 10.12
- Maximum order value: 4,999.97
- Average order value: 2,501.66
- Total order value: 250,165,907.72

## 5. Core Experimental Query

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

This query is evaluated under three indexing configurations.

### Experiment 1: Baseline without secondary indexes

The query executes without an index on `order_status`.

The experiment investigates:

- Full table scanning.
- Predicate filtering.
- Rows examined.
- Estimated execution cost.
- Actual execution statistics.

### Experiment 2: Single-column index

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

The experiment investigates:

- Indexed filtering.
- Reference access.
- Estimated cardinality.
- Index lookup behavior.

### Experiment 3: Composite index

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

The experiment investigates:

- Composite index access.
- Covering index lookup.
- Projection coverage.
- Estimated execution cost.
- Actual execution statistics.

## 6. Experimental Performance Results

Five client-side timing measurements were recorded for each status under each indexing configuration.

The following table reports the mean client-side execution and result-fetching time in milliseconds.

| Order status | Baseline | Single index | Composite index |
|---|---:|---:|---:|
| Returned | 84.24 | 16.98 | 11.37 |
| Cancelled | 93.59 | 72.39 | 50.38 |
| Pending | 94.46 | 71.81 | 67.15 |
| Delivered | 507.04 | 423.45 | 378.06 |

### Observed improvement with composite index

| Order status | Improvement over baseline |
|---|---:|
| Returned | 86.50% |
| Cancelled | 46.16% |
| Pending | 28.92% |
| Delivered | 25.44% |

The `returned` query showed the largest relative improvement in the recorded client-side timing experiment.

These timings are environment-dependent and include client-side result fetching. They are not isolated storage-engine execution times.

## 7. Execution Plan Comparison

Representative `EXPLAIN ANALYZE` results for the returned-order query:

| Metric | Baseline | Single index | Composite index |
|---|---|---|---|
| Access strategy | Table scan and filter | Index lookup | Covering index lookup |
| Estimated cost | 9,643 | 350 | 118 |
| Estimated matching rows | 9,539 | 1,000 | 1,000 |
| Actual matching rows | 1,000 | 1,000 | 1,000 |

The recorded plans demonstrate how the optimizer changes its physical access strategy when secondary indexes become available.

## 8. Cardinality Estimation Experiment

The selectivity comparison was performed using the composite index.

The following results were observed in one manual execution after refreshing table statistics.

| Status | Estimated rows | Actual rows | Estimated cost |
|---|---:|---:|---:|
| Returned | 1,000 | 1,000 | 118 |
| Cancelled | 13,088 | 7,000 | 1,527 |
| Pending | 22,674 | 12,000 | 2,645 |
| Delivered | 50,005 | 80,000 | 5,832 |

### Key observation

The optimizer estimated the returned-order cardinality accurately but produced different estimates for the remaining statuses.

This demonstrates that optimizer estimates may differ from actual cardinality.

## 9. Covering Index Experiment

The composite index contains both:

- `order_status`: filtering column.
- `customer_id`: projected column.

The observed execution plan included:

```text
Covering index lookup on query_lab_orders
using idx_status_customer
```

The traditional `EXPLAIN` output also contained:

```text
Extra: Using index
```

This confirms that the tested query could retrieve the required columns through the selected index without requiring an additional lookup for uncovered columns.

## 10. Aggregation Experiments

The project also investigates the physical execution of aggregation queries.

### COUNT

```sql
SELECT COUNT(*)
FROM query_lab_orders;
```

Observed operator:

```text
Count rows in query_lab_orders
```

### GROUP BY

```sql
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status;
```

Observed operators:

```text
Group aggregate
    -> Covering index scan
```

### HAVING

```sql
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status
HAVING COUNT(*) > 5000;
```

Observed operators:

```text
Filter
    -> Group aggregate
        -> Covering index scan
```

Four groups were generated and three satisfied the HAVING condition.

### ORDER BY

```sql
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM query_lab_orders
GROUP BY order_status
ORDER BY total_orders DESC;
```

Observed operator:

```text
Sort
    -> Group aggregate
        -> Index scan
```

### DISTINCT aggregation

```sql
SELECT
    order_status,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM query_lab_orders
GROUP BY order_status;
```

Observed operator:

```text
Covering index skip scan for deduplication
```

### Monthly aggregation

```sql
SELECT
    YEAR(order_date) AS order_year,
    MONTH(order_date) AS order_month,
    COUNT(*) AS total_orders,
    SUM(order_value) AS total_order_value
FROM query_lab_orders
GROUP BY
    YEAR(order_date),
    MONTH(order_date)
ORDER BY
    order_year,
    order_month;
```

The observed plan included:

```text
Sort
    -> Table scan on temporary result
        -> Aggregate using temporary table
            -> Table scan on query_lab_orders
```

These experiments demonstrate different physical operators used for filtering, grouping, sorting, deduplication, and temporary aggregation.

## 11. Repository Structure

```text
sql-query-processing-pipeline/
|
|-- README.md
|-- requirements.txt
|-- .gitignore
|
|-- docs/
|   |-- 01_query_processung.md
|   |-- 02_parsing_and_semantics.md
|   |-- 03_logical_vs_physical_plans.md
|   |-- 04_optimizer_and_cardinality.md
|   |-- 05_experiments_finding.md
|
|-- sql/
|   |-- 01_create_database.sql
|   |-- 02_create_table.sql
|   |-- 03_data_distribution.sql
|   |-- 04_baseline_experiment.sql
|   |-- 05_single_index.sql
|   |-- 06_composite_index.sql
|   |-- 07_selectivity_comparison.sql
|   |-- 08_aggregation_plan.sql
|
|-- scripts/
|   |-- generate_orders.py
|   |-- run_experiments.py
|
|-- results/
|   |-- baseline/
|   |-- single_index/
|   |-- composite_index/
|   |-- experiment_summary.md
|
|-- screenshots/
```

## 12. SQL Experiment Files

| File | Purpose |
|---|---|
| `01_create_database.sql` | Creates the experimental database |
| `02_create_table.sql` | Creates the InnoDB orders table |
| `03_data_distribution.sql` | Validates dataset quality and distribution |
| `04_baseline_experiment.sql` | Tests execution without secondary indexes |
| `05_single_index.sql` | Tests a single-column index |
| `06_composite_index.sql` | Tests a composite index |
| `07_selectivity_comparison.sql` | Compares cardinality and selectivity |
| `08_aggregation_plan.sql` | Investigates aggregation execution operators |

## 13. Running the Project

### Prerequisites

- MySQL 8.0 with EXPLAIN ANALYZE support.
- Python 3.
- Required Python dependencies.
- A configured MySQL connection.
- Permission to create databases, tables, and indexes.

### Install dependencies

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

### Configure environment

Create a local `.env` file using the connection settings expected by the Python scripts.

Do not commit database passwords or `.env` files to GitHub.

### Create the database

```powershell
Get-Content .\sql\01_create_database.sql | & "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p -t
```

### Create the table

```powershell
Get-Content .\sql\02_create_table.sql | & "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p -t
```

**Warning:** The table creation script drops the existing experimental table and recreates it. Existing experimental records will be deleted.

### Generate the dataset

```powershell
python .\scripts\generate_orders.py
```

### Run the SQL experiments

Execute the following files sequentially using the MySQL command-line client:

1. `03_data_distribution.sql`
2. `04_baseline_experiment.sql`
3. `05_single_index.sql`
4. `06_composite_index.sql`
5. `07_selectivity_comparison.sql`
6. `08_aggregation_plan.sql`

The index experiment scripts modify the experimental indexing configuration. Run them sequentially rather than concurrently.

### Run the automated experiment

```powershell
python .\scripts\run_experiments.py
```

The automated experiment compares indexing configurations, collects execution plans, and records repeated client-side measurements.

Inspect the existing results before rerunning because generated result files may be overwritten.

## 14. Key Findings

1. MySQL changed its physical execution strategy when different indexes were introduced.

2. The baseline query used a table scan followed by predicate filtering.

3. The single-column index enabled indexed access to matching status values.

4. The composite index enabled a covering index lookup for the tested projection.

5. The returned-order query showed the largest relative client-side timing improvement in the recorded experiment.

6. Optimizer cardinality estimates did not always match actual row counts.

7. Queries involving the same indexed column but different predicate values produced different estimated costs and cardinalities.

8. Aggregation queries used different physical operators depending on the query structure.

9. Monthly aggregation demonstrated temporary-table processing and sorting.

10. Index design involves trade-offs, including storage requirements and additional maintenance during writes.

## 15. Experimental Limitations

- The dataset is synthetic rather than production data.
- Results were collected using one local MySQL environment.
- Client-side timings include execution, communication, and result fetching.
- Buffer pool and operating-system cache conditions were not strictly controlled.
- Five repetitions provide limited statistical evidence.
- Optimizer statistics and execution plans may change between runs.
- Index maintenance overhead was not separately benchmarked.
- The experiments do not establish universal performance guarantees.
- The project documents the internal pipeline but does not implement a custom SQL parser or database engine.

## 16. Future Improvements

- Increase the dataset size to one million records.
- Compare cold-cache and warm-cache execution.
- Measure index storage overhead.
- Benchmark INSERT, UPDATE, and DELETE operations.
- Investigate histogram-based cardinality estimation.
- Compare different join algorithms.
- Investigate transaction isolation and MVCC.
- Automate statistical analysis of repeated measurements.
- Compare MySQL execution strategies with other relational database systems.

## 17. Conclusion

This project combines database theory with practical MySQL experiments to investigate how SQL queries are processed and optimized.

By introducing different indexes and inspecting execution plans, the experiments demonstrate how physical access strategies, estimated costs, cardinality, and query structure influence database execution.

The project emphasizes reproducible experimentation and distinguishes observed execution behavior from theoretical expectations.