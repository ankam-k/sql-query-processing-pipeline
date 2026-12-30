````markdown
# Experimental Findings: MySQL Query Execution

## 1. Objective

This experiment investigates how MySQL changes its physical execution strategy when different indexes are introduced.

The experiment compares:

- Baseline execution without a secondary index
- Single-column index on `order_status`
- Composite index on `order_status` and `customer_id`

The experiment was performed using MySQL 8.0 and a synthetic dataset containing 100,000 orders.

## 2. Dataset Distribution

| Order Status | Number of Records | Percentage |
|---|---:|---:|
| Delivered | 80,000 | 80% |
| Pending | 12,000 | 12% |
| Cancelled | 7,000 | 7% |
| Returned | 1,000 | 1% |
| **Total** | **100,000** | **100%** |

## 3. Query Under Investigation

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
````

The query was analyzed using:

- `EXPLAIN`
- `EXPLAIN ANALYZE`
- Five repeated Python client-side executions for each indexing strategy

The returned status was selected for detailed execution plan analysis because it represents only 1% of the dataset.

## **4. Experiment A: Baseline Execution**

No secondary index was available.

### **Execution Plan**

```plaintext
Filter: order_status = 'returned'
    -> Table scan on query_lab_orders
```

### **Observations**

- Access type: `ALL`
- Execution strategy: Table scan followed by filtering
- Estimated matching rows: 9,539
- Actual matching rows: 1,000
- Actual scanned rows: 100,000
- Optimizer cost: 9,643
- MySQL iterator completion time: 107 ms
- Average Python client time: 84.24 ms

### **Interpretation**

MySQL examined the entire table because no suitable secondary index was available for the filtering condition.

Only 1,000 of the 100,000 scanned records satisfied the condition.

The baseline cardinality estimate overestimated the actual matching records by approximately 853.9%.

This demonstrates how inaccurate cardinality estimation can affect the optimizer's understanding of the data distribution.

## **5. Experiment B: Single-Column Index**

A secondary index was introduced on the filtering column.

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

### **Execution Plan**

```plaintext
Index lookup using idx_order_status
(order_status='returned')
```

### **Observations**

- Access type: `ref`
- Execution strategy: Index lookup
- Estimated matching rows: 1,000
- Actual matching rows: 1,000
- Optimizer cost: 350
- MySQL iterator completion time: 4.5 ms
- Average Python client time: 16.98 ms

### **Interpretation**

The optimizer selected an index lookup instead of a full table scan.

The index allowed MySQL to locate entries associated with the returned status without examining every table record.

However, the query requests `customer_id`, which is not explicitly included in the single-column index.

Therefore, the single-column index is not covering for this query.

## **6. Experiment C: Composite Covering Index**

A composite index was introduced containing both the filtering column and the requested output column.

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

### **Execution Plan**

```plaintext
Covering index lookup using idx_status_customer
(order_status='returned')
```

### **Observations**

- Access type: `ref`
- Execution strategy: Covering index lookup
- Estimated matching rows: 1,000
- Actual matching rows: 1,000
- Optimizer cost: 118
- MySQL iterator completion time: 0.7 ms
- Average Python client time: 11.37 ms
- EXPLAIN Extra: `Using index`

### **Interpretation**

The composite index contains both columns required by the query:

- `order_status` for filtering
- `customer_id` for projection

MySQL can satisfy this query directly from the index without retrieving full table records for the selected columns.

This is called a **covering index lookup**.

The observed optimizer cost and execution time were lower than those of the baseline and single-column index strategies for the returned-status query.

## **7. Execution Plan Comparison**

| Metric                   | Baseline   | Single Index | Composite Index       |
| ------------------------ | ---------- | ------------ | --------------------- |
| Access type              | ALL        | ref          | ref                   |
| Execution strategy       | Table scan | Index lookup | Covering index lookup |
| Estimated matching rows  | 9,539      | 1,000        | 1,000                 |
| Actual matching rows     | 1,000      | 1,000        | 1,000                 |
| Optimizer cost           | 9,643      | 350          | 118                   |
| Iterator time (ms)       | 107        | 4.5          | 0.7                   |
| Average client time (ms) | 84.24      | 16.98        | 11.37                 |
| Result rows              | 1,000      | 1,000        | 1,000                 |

The logical query remained unchanged throughout the experiment.

However, the physical execution strategy changed depending on the available indexes.

## **8. Individual Client-Side Timing Measurements**

Each indexing strategy was tested five times using the Python MySQL connector.

### **8.1 Returned Status**

| Execution   | Baseline (ms) | Single Index (ms) | Composite Index (ms) |
| ----------- | ------------- | ----------------- | -------------------- |
| Run 1       | 83.851        | 18.020            | 22.395               |
| Run 2       | 93.378        | 15.479            | 10.046               |
| Run 3       | 84.364        | 15.354            | 7.828                |
| Run 4       | 78.448        | 14.082            | 7.194                |
| Run 5       | 81.145        | 21.989            | 9.395                |
| **Average** | **84.24**     | **16.98**         | **11.37**            |

### **8.2 Cancelled Status**

| Execution   | Baseline (ms) | Single Index (ms) | Composite Index (ms) |
| ----------- | ------------- | ----------------- | -------------------- |
| Run 1       | 83.780        | 92.066            | 41.708               |
| Run 2       | 105.247       | 50.249            | 33.810               |
| Run 3       | 125.867       | 86.652            | 69.118               |
| Run 4       | 81.138        | 72.796            | 48.732               |
| Run 5       | 71.894        | 60.164            | 58.549               |
| **Average** | **93.59**     | **72.39**         | **50.38**            |

### **8.3 Pending Status**

| Execution   | Baseline (ms) | Single Index (ms) | Composite Index (ms) |
| ----------- | ------------- | ----------------- | -------------------- |
| Run 1       | 179.832       | 84.909            | 84.797               |
| Run 2       | 79.171        | 63.613            | 50.696               |
| Run 3       | 70.807        | 66.311            | 73.054               |
| Run 4       | 53.328        | 58.036            | 60.404               |
| Run 5       | 89.179        | 86.189            | 66.781               |
| **Average** | **94.46**     | **71.81**         | **67.15**            |

### **8.4 Delivered Status**

| Execution   | Baseline (ms) | Single Index (ms) | Composite Index (ms) |
| ----------- | ------------- | ----------------- | -------------------- |
| Run 1       | 643.384       | 431.906           | 396.280              |
| Run 2       | 549.156       | 370.310           | 390.214              |
| Run 3       | 439.832       | 454.835           | 349.826              |
| Run 4       | 492.761       | 442.995           | 343.317              |
| Run 5       | 410.072       | 417.199           | 410.650              |
| **Average** | **507.04**    | **423.45**        | **378.06**           |

The variation between individual executions demonstrates why relying on a single timing measurement can be misleading.

## **9. Average Client-Side Timing Results**

| Status    | Records | Baseline (ms) | Single Index (ms) | Composite Index (ms) |
| --------- | ------- | ------------- | ----------------- | -------------------- |
| Returned  | 1,000   | 84.24         | 16.98             | 11.37                |
| Cancelled | 7,000   | 93.59         | 72.39             | 50.38                |
| Pending   | 12,000  | 94.46         | 71.81             | 67.15                |
| Delivered | 80,000  | 507.04        | 423.45            | 378.06               |

Each value represents the average of five client-side query executions.

The client-side measurement includes:

- Query submission
- MySQL query processing
- Result retrieval
- Data transfer
- Python connector overhead
- Result fetching

These measurements should not be interpreted as pure database engine execution time.

## **10. Performance Improvement**

The percentage improvement of the composite index compared with the baseline was calculated using the unrounded average timings.

```plaintext
Improvement (%) =
((Baseline Time - Composite Time) / Baseline Time) × 100
```

| Status    | Selectivity | Composite Index Improvement |
| --------- | ----------- | --------------------------- |
| Returned  | 1%          | 86.50%                      |
| Cancelled | 7%          | 46.16%                      |
| Pending   | 12%         | 28.92%                      |
| Delivered | 80%         | 25.44%                      |

### **Returned Status Calculation**

```plaintext
Baseline average  = 84.2372 ms
Composite average = 11.3716 ms
```

```plaintext
Improvement =
((84.2372 - 11.3716) / 84.2372) × 100

Improvement = 86.50%
```

### **Relative Speedup**

```plaintext
Speedup =
Baseline Time / Composite Time
```

For the returned status:

```plaintext
Speedup = 84.2372 / 11.3716

Speedup ≈ 7.41
```

The composite-index phase was approximately **7.41 times faster** than the baseline phase in terms of average client-side execution time for the returned-status query.

## **11. Selectivity and Performance Relationship**

The experiment included four statuses with different selectivity levels.

| Status    | Matching Records | Selectivity | Composite Speedup |
| --------- | ---------------- | ----------- | ----------------- |
| Returned  | 1,000            | 1%          | 7.41x             |
| Cancelled | 7,000            | 7%          | 1.86x             |
| Pending   | 12,000           | 12%         | 1.41x             |
| Delivered | 80,000           | 80%         | 1.34x             |

### **Interpretation**

The returned status showed the largest relative performance improvement.

This is consistent with the expectation that an index can be particularly beneficial when a filtering condition retrieves a small proportion of the table.

For the delivered status, the query returns 80,000 records.

Even when a covering index is used, MySQL must still produce and transfer a large result set.

Consequently, the relative improvement was smaller.

The observed relationship should not be interpreted as a universal rule that lower selectivity always produces the same performance improvement.

Other factors can influence query performance:

- Physical access strategy
- Index structure
- Result set size
- Cache conditions
- Data distribution
- Storage characteristics
- Client-side result fetching
- Optimizer estimates

The execution plans for the other three statuses have not been individually reviewed in this document.

Therefore, their timing results should not be used to claim a specific access strategy.

## **12. Cardinality Estimation Analysis**

Cardinality estimation refers to the optimizer's estimate of the number of rows produced by an operation.

### **Baseline**

| Metric                  | Value   |
| ----------------------- | ------- |
| Estimated matching rows | 9,539   |
| Actual matching rows    | 1,000   |
| Actual scanned rows     | 100,000 |

The estimation error percentage was calculated as:

```plaintext
Estimation Error (%) =
|Estimated Rows - Actual Rows| / Actual Rows × 100
```

```plaintext
= |9,539 - 1,000| / 1,000 × 100

= 853.9%
```

The baseline estimate was approximately 9.54 times the actual number of matching rows.

### **Single-Column Index**

| Metric                  | Value |
| ----------------------- | ----- |
| Estimated matching rows | 1,000 |
| Actual matching rows    | 1,000 |
| Estimation error        | 0%    |

### **Composite Index**

| Metric                  | Value |
| ----------------------- | ----- |
| Estimated matching rows | 1,000 |
| Actual matching rows    | 1,000 |
| Estimation error        | 0%    |

### **Interpretation**

The estimated cardinality became accurate after suitable indexes were introduced in this experiment.

This demonstrates the importance of database statistics and available access structures in query optimization.

However, indexes do not guarantee perfectly accurate cardinality estimates for every query.

Estimation accuracy depends on the query, statistics, data distribution and optimizer behavior.

## **13. Optimizer Cost Analysis**

The optimizer reported the following costs for the returned-status query:

| Execution Strategy              | Optimizer Cost |
| ------------------------------- | -------------- |
| Table scan and filtering        | 9,643          |
| Single-column index lookup      | 350            |
| Composite covering index lookup | 118            |

The observed costs decreased as more suitable access structures became available.

### **Important Distinction**

Optimizer cost is an internal estimate used to compare execution alternatives.

It is not:

- Execution time in milliseconds
- Actual CPU consumption
- Actual disk usage
- Actual memory usage
- Client-side response time

A lower estimated cost indicates that the optimizer considers the selected strategy less expensive according to its cost model.

Actual performance must still be evaluated through execution measurements.

## **14. Execution Strategy Comparison**

### **Baseline**

```plaintext
SQL Query
    |
    v
Table Scan
    |
    v
Read 100,000 Records
    |
    v
Apply Filter
    |
    v
Return 1,000 Records
```

### **Single-Column Index**

```plaintext
SQL Query
    |
    v
Lookup order_status Index
    |
    v
Locate Matching Index Entries
    |
    v
Retrieve Required Column Data
    |
    v
Return 1,000 Records
```

### **Composite Covering Index**

```plaintext
SQL Query
    |
    v
Lookup Composite Index
    |
    v
Locate Matching Index Entries
    |
    v
Read customer_id From Index
    |
    v
Return 1,000 Records
```

These diagrams are simplified conceptual representations of the observed strategies.

They do not represent every internal storage-engine operation.

## **15. Covering Index Analysis**

The investigated query is:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The query requires two columns.

| Column         | Purpose    |
| -------------- | ---------- |
| `order_status` | Filtering  |
| `customer_id`  | Projection |

### **Single-Column Index**

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

| Required Column | Available in Index |
| --------------- | ------------------ |
| `order_status`  | Yes                |
| `customer_id`   | No                 |

The single-column index supports filtering but does not contain all columns required by the query.

### **Composite Index**

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

| Required Column | Available in Index |
| --------------- | ------------------ |
| `order_status`  | Yes                |
| `customer_id`   | Yes                |

The composite index contains all explicitly required columns.

The observed `EXPLAIN` output reported:

```plaintext
Using index
```

This confirms index-only access for the required columns in the investigated query.

The covering index reduced the observed optimizer cost from 350 to 118 compared with the single-column index.

## **16. Independent Manual Verification**

After the automated experiment, the composite covering index was independently verified through the MySQL command-line interface.

The automated experiment had left the composite index in place.

The single-column index was temporarily recreated during manual verification.

To reproduce the composite-index-only configuration, the redundant single-column index was removed.

### **Step 1: Inspect Available Indexes**

```sql
SHOW INDEX FROM query_lab_orders;
```

This command was used to verify the available indexes before removing the redundant index.

### **Step 2: Remove the Single-Column Index**

```sql
DROP INDEX idx_order_status
ON query_lab_orders;
```

This ensured that the returned-status query was tested with the composite secondary index as the relevant available index.

### **Step 3: Refresh Table Statistics**

```sql
ANALYZE TABLE query_lab_orders;
```

This allowed MySQL to refresh relevant table and index statistics before the manual verification.

### **Step 4: Execute EXPLAIN ANALYZE**

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

### **Observed Manual Execution Plan**

```plaintext
Covering index lookup using idx_status_customer
(order_status='returned')
(cost=118 rows=1000)
(actual time=0.0521..0.455 rows=1000 loops=1)
```

### **Automated vs Manual Verification**

| Metric                   | Automated             | Manual                |
| ------------------------ | --------------------- | --------------------- |
| Execution strategy       | Covering index lookup | Covering index lookup |
| Index used               | `idx_status_customer` | `idx_status_customer` |
| Optimizer cost           | 118                   | 118                   |
| Estimated rows           | 1,000                 | 1,000                 |
| Actual rows              | 1,000                 | 1,000                 |
| Iterator completion time | 0.700 ms              | 0.455 ms              |

### **Verification Result**

Both executions confirmed the same covering index access strategy.

The optimizer cost, estimated cardinality and actual result cardinality remained consistent.

The difference in iterator completion time was observed across separate executions.

This variation may be influenced by factors such as:

- Buffer pool state
- Operating system caching
- Background activity
- Storage access
- CPU scheduling
- Measurement variability

The difference is not sufficient to establish a statistically significant performance difference between the automated and manual executions.

The manual verification confirms the execution strategy, not a guaranteed execution time.

## **17. Reproducibility**

### **Step 1: Select the Database**

Use the database containing `query_lab_orders`.

### **Step 2: Verify Dataset Distribution**

```sql
SELECT
    order_status,
    COUNT(*) AS total_records
FROM query_lab_orders
GROUP BY order_status
ORDER BY total_records;
```

Expected distribution:

| Status    | Records |
| --------- | ------- |
| Returned  | 1,000   |
| Cancelled | 7,000   |
| Pending   | 12,000  |
| Delivered | 80,000  |

### **Step 3: Inspect Existing Indexes**

```sql
SHOW INDEX FROM query_lab_orders;
```

Before starting the experiment, verify that no leftover secondary indexes influence the baseline measurement.

### **Step 4: Establish Baseline**

Ensure that the relevant secondary indexes are absent.

Run:

```sql
EXPLAIN
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

### **Step 5: Create Single-Column Index**

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

Refresh statistics:

```sql
ANALYZE TABLE query_lab_orders;
```

Repeat the execution plan analysis.

### **Step 6: Remove Single-Column Index**

```sql
DROP INDEX idx_order_status
ON query_lab_orders;
```

Removing the single-column index isolates the composite-index configuration.

### **Step 7: Create Composite Index**

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

Refresh statistics:

```sql
ANALYZE TABLE query_lab_orders;
```

Repeat:

```sql
EXPLAIN
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

### **Step 8: Repeat Client-Side Measurements**

Execute the equivalent query for each status:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'cancelled';
```

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'pending';
```

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'delivered';
```

Each query should be executed multiple times while preserving the same measurement method.

Exact execution times may vary across environments and executions.

## **18. Index Maintenance Trade-Offs**

Although the composite index produced the best observed read performance for the returned-status query, indexes are not free.

Additional indexes can introduce overhead during:

- `INSERT` operations
- `UPDATE` operations
- `DELETE` operations
- Storage allocation
- Index maintenance
- Statistics maintenance

For example, changing the order status may require MySQL to update the corresponding secondary index entries.

The composite index may also consume more storage than the single-column index because it contains an additional indexed column.

This experiment focused on read-query execution.

It did not measure:

- Index creation time
- Index storage size
- Insert performance
- Update performance
- Delete performance
- Write amplification
- Index maintenance overhead

Therefore, the experiment does not establish that the composite index is always the best choice for every workload.

Index selection should consider both read performance and write overhead.

## **19. Key Experimental Findings**

### **Finding 1: Index Availability Changes Physical Execution**

The same logical SQL query produced different physical execution strategies.

| Configuration       | Observed Strategy        |
| ------------------- | ------------------------ |
| No secondary index  | Table scan and filtering |
| Single-column index | Index lookup             |
| Composite index     | Covering index lookup    |

The SQL syntax remained unchanged.

### **Finding 2: Suitable Indexes Reduced Unnecessary Scanning**

The baseline examined all 100,000 table records.

Only 1,000 records satisfied the returned-status condition.

The indexed strategies allowed MySQL to locate matching entries more directly.

### **Finding 3: Covering Indexes Can Reduce Data Retrieval Overhead**

The composite index contained both the filtering and projected columns.

This allowed the investigated query to retrieve its required column values directly from the index.

### **Finding 4: Cardinality Estimates Influenced Optimizer Decisions**

The baseline estimate significantly overestimated the matching records.

The indexed configurations produced accurate estimates for the investigated query.

### **Finding 5: Selectivity Influenced Observed Performance Benefits**

The returned status represented only 1% of the dataset and showed the largest relative improvement.

The delivered status represented 80% of the dataset and showed a smaller relative improvement.

### **Finding 6: Result Set Size Matters**

Returning 80,000 records requires substantial result processing and fetching.

An index cannot eliminate the work associated with returning records that the query explicitly requests.

### **Finding 7: Optimizer Cost and Actual Execution Time Are Different**

The experiment recorded both optimizer cost and measured execution time.

They serve different purposes and should not be treated as interchangeable metrics.

### **Finding 8: Repeated Measurements Improve Interpretation**

Individual timing measurements varied across executions.

Using multiple measurements provided a more representative average than relying on one execution alone.

## **20. Measurement Limitations**

The experimental results should be interpreted with the following limitations:

- The dataset is synthetic.
- The experiment was performed on a local MySQL 8.0 server.
- The dataset contains 100,000 records.
- Only five client-side timing measurements were collected for each status and configuration.
- Client timings include query execution, result fetching and Python connector overhead.
- MySQL iterator times were obtained from `EXPLAIN ANALYZE`.
- The iterator times shown are from observed executions, not averages of five independent server-side measurements.
- Optimizer cost is an internal relative estimate, not elapsed time in milliseconds.
- Buffer pool conditions were not independently controlled.
- Operating system cache conditions were not independently controlled.
- The five repeated executions should not be interpreted as independent cold-cache measurements.
- The execution order was baseline, single index and composite index.
- Cache warming and execution order may have influenced the results.
- Background system activity may have introduced timing variability.
- The detailed execution plan analysis focused on the returned-status query.
- The other three statuses have recorded client timings, but their execution plans have not been individually reviewed in this document.
- Index storage and write-operation overhead were not measured.
- The observations are specific to the tested environment, dataset and queries.

These limitations do not invalidate the observed execution strategies, but they restrict the generalization of the timing results.

## **21. Raw Experimental Results**

The complete execution plans and individual timing measurements generated by the experiment are available in the following directories:

- Baseline results
- Single-index results
- Composite-index results

### **Baseline Results**

```plaintext
results/baseline/
```

Contains the recorded execution plans and timing measurements for the configuration without a secondary index.

### **Single-Index Results**

```plaintext
results/single_index/
```

Contains the recorded execution plans and timing measurements for the single-column index configuration.

### **Composite-Index Results**

```plaintext
results/composite_index/
```

Contains the recorded execution plans and timing measurements for the composite-index configuration.

The summary of the experimental measurements is available in:

```plaintext
results/experiment_summary.md
```

## **22. Final Experimental Summary**

The experiment successfully compared three indexing configurations using the same logical query and synthetic dataset.

For the returned-status query:

| Metric              | Baseline | Single Index | Composite Index |
| ------------------- | -------- | ------------ | --------------- |
| Optimizer cost      | 9,643    | 350          | 118             |
| Estimated rows      | 9,539    | 1,000        | 1,000           |
| Actual rows         | 1,000    | 1,000        | 1,000           |
| Iterator time       | 107 ms   | 4.5 ms       | 0.7 ms          |
| Average client time | 84.24 ms | 16.98 ms     | 11.37 ms        |

The composite covering index produced:

- The lowest observed optimizer cost
- The lowest observed MySQL iterator completion time
- The lowest average client-side execution time
- Accurate estimated cardinality for the investigated query
- Index-only access to the required columns
- An average client-side speedup of approximately 7.41x compared with the baseline

## **23. Conclusion**

The experiment demonstrates that SQL query performance depends on the physical access strategy selected by the database optimizer.

A logically equivalent query can produce different physical execution plans depending on:

- Available indexes
- Data distribution
- Cardinality estimates
- Selectivity
- Optimizer cost calculations
- Required output columns

For the tested returned-status query, the composite covering index produced the lowest observed optimizer cost, MySQL iterator completion time and average client-side execution time among the three configurations.

The experiment also demonstrates that the performance benefit of an index depends on the characteristics of the query and the underlying data.

The independent manual verification confirmed the same covering index execution strategy observed during the automated experiment.

These findings illustrate why database query optimization should be evaluated using actual execution plans and measured results rather than SQL syntax alone.

The central lesson from this experiment is that understanding how the database executes a query is essential for designing efficient data retrieval strategies.