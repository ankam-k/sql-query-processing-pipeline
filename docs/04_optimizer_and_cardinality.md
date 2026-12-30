# Query Optimizer, Cardinality and Selectivity

## 1. Introduction

When a SQL query is submitted to MySQL, the database can potentially execute it using different strategies.

For example, MySQL may:

- Scan the entire table.
- Use a single-column index.
- Use a composite index.
- Use a covering index.
- Apply different filtering and joining strategies.

The component responsible for evaluating these alternatives is called the **query optimizer**.

The query optimizer attempts to choose an efficient execution plan based on available information, including:

- Table statistics.
- Available indexes.
- Estimated number of matching rows.
- Data distribution.
- Estimated execution costs.
- Required columns.
- Filtering conditions.

This document explains how the optimizer makes decisions and how cardinality, selectivity, statistics, and indexing influence those decisions.

The concepts are demonstrated using the actual experiments performed on the `query_lab_orders` table.

---

## 2. Query Used in This Project

The primary query used in the experiment is:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The objective is to retrieve the customer IDs associated with returned orders.

MySQL must determine an appropriate strategy for locating these records.

The query does not explicitly specify:

- Whether to scan the table.
- Which index to use.
- How many records to examine.
- Whether to retrieve additional table records.

These decisions are influenced by the optimizer and the available physical database structures.

---

## 3. What Is a Query Optimizer?

A query optimizer is a database component that evaluates possible execution strategies and selects a plan intended to execute the query efficiently.

The optimizer does not simply follow the written order of SQL clauses as an execution instruction.

Instead, it interprets the requested operation and considers suitable alternatives.

For the project query, possible access strategies include:

```text
Option 1: Full table scan

Option 2: Lookup using an index on order_status

Option 3: Lookup using an index on
          order_status and customer_id
```

The optimizer estimates the cost of these alternatives using the information available to it.

A simplified optimizer workflow is:

```text
              Validated SQL Query
                       |
                       v
              Identify Operations
                       |
                       v
              Identify Access Paths
                       |
                       v
              Estimate Matching Rows
                       |
                       v
              Estimate Plan Costs
                       |
                       v
              Select Execution Plan
                       |
                       v
                    Execution
```

This is a conceptual representation. Actual optimizer implementations can combine and reorganize these steps.

---

## 4. Why Does the Database Need an Optimizer?

The same result can often be produced using multiple physical strategies.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

One strategy is to examine every table record and check whether its status is `returned`.

Another strategy is to use an index to locate matching entries.

Another is to use an index containing both the filtering and requested output columns.

All three strategies can satisfy the query.

However, they can differ significantly in:

- Number of records examined.
- Number of index entries accessed.
- Number of additional table lookups.
- Memory and storage access requirements.
- Estimated execution cost.
- Actual execution time.

The optimizer helps select an appropriate strategy rather than requiring the user to manually specify every physical operation.

---

## 5. What Is Cardinality?

Cardinality is a term used in databases with meanings that depend on the context.

Two common meanings are:

1. The number of rows in a relation or query result.
2. The number of distinct values in a column.

### 5.1 Row cardinality

Row cardinality refers to the number of rows in a table or produced by an operation.

For example:

```sql
SELECT *
FROM query_lab_orders;
```

The table contains:

```text
100,000 rows
```

Its row cardinality is 100,000.

For the filtered query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The actual result contains:

```text
1,000 rows
```

The result cardinality is 1,000.

### 5.2 Distinct-value cardinality

Distinct-value cardinality refers to the number of unique values in a column.

For example, the generated dataset contains four order statuses:

```text
delivered
pending
cancelled
returned
```

Therefore, the actual distinct-value cardinality of `order_status` is:

```text
4
```

These two meanings should not be confused.

A table can contain 100,000 rows while a particular column contains only four distinct values.

---

## 6. Cardinality in the Project Dataset

The experiment uses a generated table containing 100,000 order records.

The data distribution is:

| Order status | Number of rows | Percentage |
|---|---:|---:|
| delivered | 80,000 | 80% |
| pending | 12,000 | 12% |
| cancelled | 7,000 | 7% |
| returned | 1,000 | 1% |
| **Total** | **100,000** | **100%** |

The total table cardinality is:

```text
100,000
```

The result cardinalities for the different status filters are:

| Filter condition | Actual result cardinality |
|---|---:|
| order_status = 'delivered' | 80,000 |
| order_status = 'pending' | 12,000 |
| order_status = 'cancelled' | 7,000 |
| order_status = 'returned' | 1,000 |

The distinct-value cardinality of the status column is:

```text
4
```

The distribution is intentionally uneven.

This is useful because it allows us to study queries returning both small and large portions of the same table.

---

## 7. What Is Cardinality Estimation?

Before executing a query, the optimizer generally needs to estimate how many rows different operations will produce.

This process is called **cardinality estimation**.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Before execution, the optimizer needs to estimate:

- How many rows satisfy the condition.
- How many rows or index entries may need to be examined.
- How much work different access methods may require.

The optimizer uses estimates because obtaining the exact result cardinality in advance could require performing the operation it is trying to optimize.

Estimated cardinality is therefore a prediction based on available information.

Actual cardinality is the number of rows observed when the query is executed.

---

## 8. Estimated Cardinality vs Actual Cardinality

MySQL provides both estimated and actual information when using `EXPLAIN ANALYZE`.

Consider the observed baseline plan:

```text
-> Filter: (query_lab_orders.order_status = 'returned')
   (cost=9643 rows=9539)
   (actual time=0.375..107 rows=1000 loops=1)

    -> Table scan on query_lab_orders
       (cost=9643 rows=95392)
       (actual time=0.367..83.9 rows=100000 loops=1)
```

The filter contains two different row counts.

```text
rows=9539
```

This is the estimated number of rows produced by the filter.

```text
actual rows=1000
```

This is the number of rows actually produced when the query was executed.

The comparison is:

| Metric | Estimated | Actual |
|---|---:|---:|
| Table scan rows | 95,392 | 100,000 |
| Filter output rows | 9,539 | 1,000 |

The optimizer estimated substantially more matching rows than the filter actually produced.

This difference is an example of cardinality estimation error.

It does not mean that the query returned incorrect data. The query still returned the correct 1,000 matching rows.

The difference is between the optimizer's prediction and the observed execution result.

---

## 9. Cardinality Estimation Error

Cardinality estimation error occurs when the estimated number of rows differs from the actual number of rows.

For the baseline filter:

```text
Estimated rows = 9,539
Actual rows    = 1,000
```

The optimizer overestimated the number of matching rows.

A simple signed percentage error relative to the actual count can be calculated as:

```text
Percentage error =
(Estimated rows - Actual rows) / Actual rows × 100
```

For the baseline filter:

```text
= (9,539 - 1,000) / 1,000 × 100

= 8,539 / 1,000 × 100

= 853.9%
```

The estimate was approximately 9.54 times the actual number of matching rows.

Another commonly used estimation error measure is Q-error.

For positive estimated and actual values:

```text
Q-error = max(Estimated / Actual, Actual / Estimated)
```

For this experiment:

```text
Q-error = max(9,539 / 1,000, 1,000 / 9,539)

Q-error = 9.539
```

A Q-error of 1 represents an exact estimate.

Higher values indicate greater estimation differences.

These calculations are educational measures derived from the observed plan. They are not additional measurements performed by MySQL.

---

## 10. Why Cardinality Estimation Matters

The optimizer uses estimated row counts to evaluate the potential cost of execution strategies.

Suppose a query can use either:

- A table scan.
- An index lookup.

If the optimizer expects only a small number of matching rows, an index lookup may be attractive.

If it expects a large proportion of the table to match, a table scan may be competitive.

Cardinality estimates can influence:

- Index selection.
- Table access methods.
- Join order.
- Join algorithms.
- Filtering strategies.
- Estimated processing costs.
- Temporary data processing requirements.

In complex queries, an estimation error in an early operation can affect later decisions.

For example, underestimating the number of rows entering a join may lead the optimizer to underestimate the work required by the join.

Therefore, accurate cardinality estimates are important for effective query optimization.

However, an inaccurate estimate does not automatically produce a poor plan. The final decision depends on the available alternatives and cost calculations.

---

## 11. What Is Selectivity?

Selectivity describes the proportion of rows that satisfy a particular condition.

A commonly used definition is:

```text
Selectivity =
Number of matching rows / Total number of rows
```

Selectivity can also be expressed as a percentage:

```text
Selectivity percentage =
Matching rows / Total rows × 100
```

Consider the returned-order query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The dataset contains:

```text
Total rows    = 100,000
Matching rows = 1,000
```

Therefore:

```text
Selectivity = 1,000 / 100,000

            = 0.01

            = 1%
```

Only 1% of the table satisfies the condition.

The selectivity of this predicate is low in terms of the fraction of rows returned.

In informal database discussions, an index that helps isolate a small fraction of records may be described as selective or highly discriminating. The important point is to distinguish the fraction of matching rows from the ability of an access path to avoid examining unrelated records.

---

## 12. Selectivity of All Order Statuses

The generated dataset provides four different selectivity levels.

| Order status | Matching rows | Total rows | Selectivity |
|---|---:|---:|---:|
| returned | 1,000 | 100,000 | 1% |
| cancelled | 7,000 | 100,000 | 7% |
| pending | 12,000 | 100,000 | 12% |
| delivered | 80,000 | 100,000 | 80% |

The calculations are:

### Returned orders

```text
1,000 / 100,000 × 100 = 1%
```

### Cancelled orders

```text
7,000 / 100,000 × 100 = 7%
```

### Pending orders

```text
12,000 / 100,000 × 100 = 12%
```

### Delivered orders

```text
80,000 / 100,000 × 100 = 80%
```

This distribution makes the table useful for comparing the behavior of queries that retrieve different proportions of the same dataset.

---

## 13. Visualizing Selectivity

The status distribution can be represented as follows.

```text
returned    | █ 1%

cancelled   | ████ 7%

pending     | ██████ 12%

delivered   | ████████████████████████████████████████ 80%
```

The `returned` condition identifies a small fraction of the table.

The `delivered` condition identifies the majority of the table.

The two conditions are:

```sql
WHERE order_status = 'returned'
```

and:

```sql
WHERE order_status = 'delivered'
```

Although both conditions use the same column and the same equality operator, they produce very different numbers of matching rows.

The optimizer may therefore estimate different costs for the two queries.

The presence of an index does not mean every status query will have the same performance.

---

## 14. Selectivity vs Distinct-Value Cardinality

A column having a small number of distinct values does not mean every value occurs equally often.

The `order_status` column has four distinct values.

If the values were uniformly distributed, each status would occur approximately 25,000 times.

However, the actual distribution is:

| Status | Uniform expectation | Actual rows |
|---|---:|---:|
| delivered | 25,000 | 80,000 |
| pending | 25,000 | 12,000 |
| cancelled | 25,000 | 7,000 |
| returned | 25,000 | 1,000 |

The distribution is skewed.

Knowing only that there are four distinct values does not provide the complete frequency distribution.

This is important because the optimizer needs to estimate how many rows a particular value is likely to match.

The actual selectivity of `returned` is 1%, while the actual selectivity of `delivered` is 80%.

This difference can influence the estimated usefulness of an index.

---

## 15. What Are Database Statistics?

Database statistics are pieces of information maintained by the database to help estimate query execution behavior.

Depending on the database engine and configuration, statistics can include information about:

- Approximate table row counts.
- Index cardinality.
- Distinct-value estimates.
- Index distribution.
- Key prefixes.
- Histograms.
- Data distribution.

The optimizer uses these statistics to estimate the number of rows that operations are expected to produce.

Statistics are important because the optimizer usually does not inspect every record before choosing an execution plan.

Instead, it uses available metadata and statistical information to make predictions.

The quality and freshness of statistics can influence the accuracy of those predictions.

---

## 16. Viewing Index Statistics in MySQL

MySQL provides the following command to inspect indexes:

```sql
SHOW INDEX FROM query_lab_orders;
```

The output can include information such as:

| Field | Description |
|---|---|
| Table | Table containing the index |
| Non_unique | Whether duplicate key values are permitted |
| Key_name | Name of the index |
| Seq_in_index | Position of the column in the index |
| Column_name | Indexed column |
| Collation | Index sort information |
| Cardinality | Estimated number of unique values for the index or prefix |
| Null | Whether the indexed column permits NULL |
| Index_type | Type of index |

The `Cardinality` field in `SHOW INDEX` is an estimate.

It should not automatically be treated as the exact number of distinct values.

For the composite index:

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

The index contains two ordered key columns.

```text
Position 1: order_status
Position 2: customer_id
```

The statistics associated with these key prefixes can help the optimizer estimate the usefulness of the index.

---

## 17. Refreshing Table Statistics

MySQL provides the following statement:

```sql
ANALYZE TABLE query_lab_orders;
```

This statement updates key distribution statistics used by the optimizer.

It can be useful after:

- Large data insertions.
- Significant changes in data distribution.
- Index creation.
- Major modifications to the table.

In the experiment, the command was used after index changes.

```sql
ANALYZE TABLE query_lab_orders;
```

A successful result may appear as:

```text
Table                          Op       Msg_type    Msg_text
sql_query_lab.query_lab_orders analyze  status      OK
```

The exact output can vary.

Refreshing statistics does not guarantee that every estimate becomes exact.

It provides updated information that can help the optimizer make decisions.

Statistics collection can involve sampling, and estimates can still differ from actual values.

---

## 18. What Is a Histogram?

A histogram is a statistical structure that describes the distribution of values in a column.

Histograms can help the optimizer understand how frequently different values occur.

This is especially useful when values are unevenly distributed.

Consider the project dataset:

| Status | Frequency |
|---|---:|
| delivered | 80,000 |
| pending | 12,000 |
| cancelled | 7,000 |
| returned | 1,000 |

A distribution-aware estimate can distinguish between common and rare values.

For example:

```text
returned  → approximately 1%
delivered → approximately 80%
```

A uniform assumption based only on four distinct values would suggest approximately 25% for each status.

A histogram can provide more detailed distribution information than a simple uniform estimate.

However, the optimizer's actual use of histograms depends on the available statistics, access paths, MySQL version, and configuration.

---

## 19. Creating a Histogram in MySQL

MySQL 8 supports column histogram statistics.

The following statement can be used to create or update a histogram on `order_status`:

```sql
ANALYZE TABLE query_lab_orders
UPDATE HISTOGRAM ON order_status
WITH 100 BUCKETS;
```

This requests a histogram with up to 100 buckets.

Because the generated status column contains only four distinct values, the histogram does not need 100 distinct value groups to represent this distribution.

After creating the histogram, the query plan can be inspected again:

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The actual plan can be inspected using:

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Histogram metadata can be inspected using:

```sql
SELECT
    SCHEMA_NAME,
    TABLE_NAME,
    COLUMN_NAME,
    HISTOGRAM
FROM information_schema.COLUMN_STATISTICS
WHERE SCHEMA_NAME = 'sql_query_lab'
  AND TABLE_NAME = 'query_lab_orders';
```

To remove the histogram:

```sql
ANALYZE TABLE query_lab_orders
DROP HISTOGRAM ON order_status;
```

**Important:** Histogram creation and removal change optimizer statistics. The histogram commands in this section are optional additional experiments and were not part of the measured baseline, single-index, or composite-index results documented in this project.

No measured improvement from histograms is claimed.

---

## 20. Cardinality Estimates in the Three Experiments

The observed plans for returned orders produced the following estimates.

### Baseline plan

```text
Estimated filter rows: 9,539
Actual filter rows: 1,000
```

### Single-column index plan

```text
Estimated rows: 1,000
Actual rows: 1,000
```

### Composite covering index plan

```text
Estimated rows: 1,000
Actual rows: 1,000
```

The comparison is:

| Plan | Estimated rows | Actual rows | Difference |
|---|---:|---:|---:|
| Baseline | 9,539 | 1,000 | 8,539 |
| Single index | 1,000 | 1,000 | 0 |
| Composite index | 1,000 | 1,000 | 0 |

The baseline overestimated the result cardinality.

The two indexed plans produced exact row estimates for the observed returned-order query.

The indexed estimates demonstrate how available index statistics can help the optimizer estimate matching rows.

This does not mean that index-based estimates are always exact.

Other conditions, data distributions, sampling behavior, and query structures can produce different estimation errors.

---

## 21. Why Did the Indexed Estimates Become More Accurate?

The generated status distribution is highly uneven.

Without the experiment status index, the optimizer estimated:

```text
9,539 matching rows
```

The actual number was:

```text
1,000 matching rows
```

After introducing the status index, the observed estimate became:

```text
1,000 matching rows
```

The index provided an additional access structure and associated statistical information that MySQL could use when estimating the equality condition.

The composite index also produced an estimate of 1,000 rows.

The important observation is:

```text
More useful optimizer information
                |
                v
Potentially better row estimates
                |
                v
Better comparison of access strategies
```

The exact internal estimation method should not be assumed solely from the output.

The observed evidence supports the conclusion that the indexed plans produced more accurate estimates in this experiment.

It does not establish a universal rule for every MySQL query.

---

## 22. What Is Cost-Based Optimization?

Cost-based optimization is an approach in which the database estimates the relative cost of different execution strategies.

The optimizer considers available plans and attempts to select a plan with a favorable estimated cost.

For the project query, the observed estimated costs were:

| Plan | Estimated cost |
|---|---:|
| Baseline table scan | 9,643 |
| Single-column index lookup | 350 |
| Composite covering index lookup | 118 |

The comparison is:

```text
Full table scan
Cost: 9,643
       |
       v
Single-column index lookup
Cost: 350
       |
       v
Composite covering index lookup
Cost: 118
```

The composite covering index plan had the lowest observed estimated cost among the three experiment stages.

These values help explain why MySQL considered the available index-based access paths attractive for the tested query.

The costs are optimizer estimates, not direct measurements of time.

---

## 23. What Is Included in Estimated Cost?

The exact cost model depends on the database implementation.

Estimated cost can be influenced by factors such as:

- Number of records expected to be processed.
- Number of index entries expected to be accessed.
- Cost of navigating an index.
- Cost of retrieving table records.
- Filtering operations.
- Join operations.
- Sorting and temporary processing.
- Estimated storage and processing work.

For example, a single-column index may require:

```text
Locate matching index entries
             |
             v
Retrieve additional record information
             |
             v
Produce result
```

A covering index may require:

```text
Locate matching index entries
             |
             v
Read required values from index
             |
             v
Produce result
```

The covering plan can avoid additional table-record access for the required query columns.

This can reduce the estimated work.

The simplified diagrams do not reproduce the complete MySQL cost model.

---

## 24. Estimated Cost Is Not Execution Time

Consider the observed composite index plan:

```text
(cost=118 rows=1000)
(actual time=0.0521..0.455 rows=1000 loops=1)
```

There are two different types of information.

### Estimated cost

```text
118
```

This is an internal estimate used by the optimizer.

### Actual timing

```text
0.0521..0.455 milliseconds
```

This is the observed timing reported by `EXPLAIN ANALYZE` for the operator.

The following interpretation is incorrect:

```text
cost=118 means 118 milliseconds
```

The correct interpretation is:

```text
cost=118 is an estimated optimizer cost value
```

Actual execution performance must be measured separately.

A lower estimated cost often indicates that the optimizer expects a plan to require less work, but it does not guarantee a proportionally lower elapsed time.

---

## 25. Understanding the Single-Column Index

The single-column index used in the experiment is:

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

The index is ordered by the `order_status` key.

A simplified conceptual representation is:

```text
idx_order_status

cancelled
cancelled
delivered
delivered
pending
pending
returned
returned
```

The actual index contains many more entries.

For the query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

MySQL can locate the entries corresponding to `returned`.

However, the query also requests:

```sql
customer_id
```

The single-column index does not explicitly contain `customer_id` as a key column.

MySQL may therefore need to retrieve additional record information to obtain the requested customer IDs.

The observed plan was:

```text
Index lookup using idx_order_status
```

with an estimated cost of:

```text
350
```

The index reduced the need for a full table scan, but it did not cover all the columns required by the query.

---

## 26. Understanding the Composite Index

The composite index used in the experiment is:

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

A composite index contains multiple ordered key columns.

In this case:

```text
First key:  order_status
Second key: customer_id
```

A simplified representation is:

```text
order_status       customer_id
------------       -----------
cancelled          105
cancelled          420
delivered          115
delivered          260
pending            130
returned           210
returned           850
```

The values above are illustrative.

The index is organized according to the combined key order.

MySQL can use the first column to locate the entries associated with `returned`.

The matching entries also contain the customer ID values.

Therefore, the index can provide both:

- The filtering information.
- The requested output information.

The observed plan was:

```text
Covering index lookup using idx_status_customer
```

with an estimated cost of:

```text
118
```

---

## 27. Composite Index Column Order

The order of columns in a composite index is important.

Consider:

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

The index key order is:

```text
(order_status, customer_id)
```

This order can support conditions involving:

```sql
WHERE order_status = 'returned'
```

and conditions involving both columns:

```sql
WHERE order_status = 'returned'
  AND customer_id = 210;
```

The leading indexed column is `order_status`.

Now consider a different index:

```sql
CREATE INDEX idx_customer_status
ON query_lab_orders(customer_id, order_status);
```

Its key order is:

```text
(customer_id, order_status)
```

This index is organized primarily by customer ID.

A query filtering only by `order_status` may not be able to use this index for an efficient ordinary lookup on the leading key prefix.

The optimizer may still consider other access strategies depending on the query and database capabilities.

The general leftmost-prefix principle is:

| Index | Query condition | Ordinary leading-prefix support |
|---|---|---|
| (order_status, customer_id) | order_status | Yes |
| (order_status, customer_id) | order_status and customer_id | Yes |
| (customer_id, order_status) | customer_id | Yes |
| (customer_id, order_status) | order_status only | No ordinary leading-prefix lookup |

Column order should be selected according to actual query patterns rather than simply placing every frequently used column into an index.

---

## 28. What Is a Covering Index?

A covering index is an index that contains all the information required by a particular query.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The required columns are:

| Column | Purpose |
|---|---|
| order_status | Filtering |
| customer_id | Result output |

The composite index is:

```sql
(order_status, customer_id)
```

Both required columns are present in the index.

Therefore, the index can cover this query.

Conceptually:

```text
Query requires:
- order_status
- customer_id

Index contains:
- order_status
- customer_id

Result:
Covering index access is possible
```

The observed MySQL plan explicitly confirmed:

```text
Covering index lookup
```

A covering index can reduce additional table-record lookups because the required values can be obtained from the index.

Coverage depends on the query.

For example:

```sql
SELECT customer_id, order_value
FROM query_lab_orders
WHERE order_status = 'returned';
```

The query additionally requires `order_value`.

The existing composite index does not explicitly include that column, so it does not cover all the requested values in the same way.

---

## 29. Comparing Optimizer Decisions Across Experiments

The experiment was performed in three indexing stages.

### Stage 1: Baseline

No experiment secondary index was available on `order_status`.

Observed access path:

```text
Table scan
```

Estimated filter rows:

```text
9,539
```

Actual filter rows:

```text
1,000
```

Estimated plan cost:

```text
9,643
```

### Stage 2: Single-column index

Index:

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

Observed access path:

```text
Index lookup
```

Estimated rows:

```text
1,000
```

Actual rows:

```text
1,000
```

Estimated plan cost:

```text
350
```

### Stage 3: Composite covering index

Index:

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

Observed access path:

```text
Covering index lookup
```

Estimated rows:

```text
1,000
```

Actual rows:

```text
1,000
```

Estimated plan cost:

```text
118
```

The optimizer selected different physical access paths as the available index structures changed.

---

## 30. Summary of Estimated Costs

The estimated cost comparison is:

| Experiment | Estimated cost | Actual matching rows |
|---|---:|---:|
| Baseline | 9,643 | 1,000 |
| Single index | 350 | 1,000 |
| Composite index | 118 | 1,000 |

### Cost reduction from baseline to single index

```text
Cost reduction =
(Baseline cost - Single index cost)
/
Baseline cost × 100
```

```text
= (9,643 - 350) / 9,643 × 100

= 96.37%
```

### Cost reduction from single index to composite index

```text
= (350 - 118) / 350 × 100

= 66.29%
```

### Cost reduction from baseline to composite index

```text
= (9,643 - 118) / 9,643 × 100

= 98.78%
```

These percentages describe relative changes in the observed optimizer cost estimates.

They do not represent percentage improvements in actual execution time.

The estimated cost values are specific to the observed plans and database environment.

---

## 31. Actual Execution Timing Comparison

The observed `EXPLAIN ANALYZE` operator timings for returned orders were:

| Plan | First row time | Final operator time |
|---|---:|---:|
| Baseline | 0.375 ms | 107 ms |
| Single index | 0.497 ms | 4.5 ms |
| Composite index | 0.0521 ms | 0.455 ms |

The final operator timings are visualized below:

```text
Baseline:
107 ms
   |
   v
Single-column index:
4.5 ms
   |
   v
Composite covering index:
0.455 ms
```

These are individual observed execution-plan measurements.

They are separate from the repeated client-side timings collected by the automated experiment script.

The actual timing values can vary because of:

- Buffer pool state.
- Operating system caching.
- Storage behavior.
- CPU scheduling.
- Concurrent workload.
- Database configuration.
- Measurement variation.

The results demonstrate the observed difference between the three access paths, not a guaranteed performance ratio for every execution.

---

## 32. Repeated Client-Side Timing Results

The automated experiment collected five client-side execution timings for each indexing stage and order status.

For returned orders, the recorded measurements were:

### Baseline

```text
83.851 ms
93.378 ms
84.364 ms
78.448 ms
81.145 ms
```

Mean:

```text
84.237 ms
```

### Single-column index

```text
18.020 ms
15.479 ms
15.354 ms
14.082 ms
21.989 ms
```

Mean:

```text
16.985 ms
```

### Composite covering index

```text
22.395 ms
10.046 ms
7.828 ms
7.194 ms
9.395 ms
```

Mean:

```text
11.372 ms
```

The comparison is:

| Experiment | Mean client-side time |
|---|---:|
| Baseline | 84.237 ms |
| Single index | 16.985 ms |
| Composite index | 11.372 ms |

The composite index produced the lowest mean client-side execution time for returned orders in the recorded experiment.

Client-side timings can include database communication, query execution, result fetching, and driver-related overhead.

They should not be interpreted as pure storage-engine execution times.

---

## 33. Client-Side Timing Across Different Selectivities

The experiment also compared queries for the other order statuses.

The recorded mean client-side timings were:

| Status | Matching rows | Baseline | Single index | Composite index |
|---|---:|---:|---:|---:|
| returned | 1,000 | 84.237 ms | 16.985 ms | 11.372 ms |
| cancelled | 7,000 | 93.585 ms | 72.385 ms | 50.383 ms |
| pending | 12,000 | 94.463 ms | 71.812 ms | 67.146 ms |
| delivered | 80,000 | 507.041 ms | 423.449 ms | 378.057 ms |

The corresponding selectivities are:

| Status | Selectivity |
|---|---:|
| returned | 1% |
| cancelled | 7% |
| pending | 12% |
| delivered | 80% |

The experiment shows that the observed performance difference varies according to the number of matching rows.

For returned orders, the composite index reduced the mean client-side time from approximately 84.237 ms to 11.372 ms.

For delivered orders, the mean decreased from approximately 507.041 ms to 378.057 ms.

The absolute and relative benefits are not identical across the different status values.

These timings demonstrate that query performance depends on more than the existence of an index.

They do not, by themselves, prove which exact physical access method was selected for every status value. Individual execution plans should be inspected before making that claim.

---

## 34. Relative Improvement in Client-Side Timing

The relative reduction in mean client-side time can be calculated as:

```text
Improvement =
(Baseline mean - Composite mean)
/
Baseline mean × 100
```

The results are:

| Status | Baseline mean | Composite mean | Time reduction |
|---|---:|---:|---:|
| returned | 84.237 ms | 11.372 ms | 86.50% |
| cancelled | 93.585 ms | 50.383 ms | 46.16% |
| pending | 94.463 ms | 67.146 ms | 28.92% |
| delivered | 507.041 ms | 378.057 ms | 25.44% |

For returned orders, the approximate speedup ratio is:

```text
Speedup =
Baseline mean / Composite mean
```

```text
= 84.237 / 11.372

≈ 7.41
```

The composite-index experiment completed in approximately one-seventh of the mean client-side time of the baseline for the returned-order query.

This is a result from the generated dataset and the recorded local environment.

It should not be presented as a universal MySQL performance guarantee.

---

## 35. Why a Low-Frequency Value Can Benefit From an Index

Consider the returned-order query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Only 1,000 out of 100,000 records match.

Without a suitable index, the database may need to scan all 100,000 rows.

With a suitable index, the database can navigate to the matching index entries.

The conceptual comparison is:

### Baseline

```text
100,000 table records
          |
          v
Examine records
          |
          v
Identify 1,000 matches
```

### Indexed access

```text
Index structure
       |
       v
Locate matching key range
       |
       v
Retrieve 1,000 matching entries
```

The index can reduce the amount of unrelated data that needs to be examined.

This is especially useful when the matching fraction is small and the index provides an efficient access path.

However, the total cost also depends on whether additional table lookups are required.

A covering index can reduce those additional lookups for queries whose required columns are available in the index.

---

## 36. Why an Index May Be Less Attractive for Frequent Values

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'delivered';
```

The generated dataset contains 80,000 delivered orders.

The selectivity is:

```text
80,000 / 100,000 × 100 = 80%
```

A large portion of the table matches this condition.

If an index is noncovering, retrieving many corresponding table records can involve substantial additional work.

The optimizer may compare:

- Reading many index entries and retrieving corresponding records.
- Scanning a large portion of the table directly.

Depending on the cost estimates, a table scan may be preferable.

A covering index changes this comparison because the required output values may be available directly in the index.

Even then, reading a large number of index entries still requires work.

The important principle is:

```text
Index exists
    does not necessarily mean
Index lookup is always the cheapest strategy
```

The optimizer considers the estimated costs of available access paths.

---

## 37. Reproducing the Baseline Experiment

To reproduce the baseline stage, first select the database:

```sql
USE sql_query_lab;
```

Inspect the current indexes:

```sql
SHOW INDEX FROM query_lab_orders;
```

If the experiment indexes exist, remove them:

```sql
DROP INDEX idx_order_status
ON query_lab_orders;
```

```sql
DROP INDEX idx_status_customer
ON query_lab_orders;
```

A `DROP INDEX` statement can return an error if the specified index does not exist.

Verify that the experiment indexes have been removed:

```sql
SHOW INDEX FROM query_lab_orders;
```

Refresh statistics:

```sql
ANALYZE TABLE query_lab_orders;
```

Inspect the estimated plan:

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Inspect the actual plan:

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The baseline comparison should be performed without either experiment status index.

The table's primary key remains present.

---

## 38. Reproducing the Single-Index Experiment

Create the single-column index:

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

Refresh statistics:

```sql
ANALYZE TABLE query_lab_orders;
```

Inspect the available indexes:

```sql
SHOW INDEX FROM query_lab_orders;
```

Inspect the estimated plan:

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Inspect the actual plan:

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Compare:

- Estimated rows.
- Actual rows.
- Estimated cost.
- Access method.
- Actual operator timing.

For an isolated comparison, the composite experiment index should not be available during this stage.

Otherwise, MySQL may select the composite index.

---

## 39. Reproducing the Composite-Index Experiment

Remove the single-column index:

```sql
DROP INDEX idx_order_status
ON query_lab_orders;
```

Create the composite index:

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

Refresh statistics:

```sql
ANALYZE TABLE query_lab_orders;
```

Verify the available indexes:

```sql
SHOW INDEX FROM query_lab_orders;
```

Inspect the estimated plan:

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Inspect the actual plan:

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The observed plan used:

```text
Covering index lookup using idx_status_customer
```

Compare the resulting plan with the baseline and single-column index experiments.

---

## 40. Comparing Selectivity Using SQL

The actual distribution can be verified using:

```sql
SELECT
    order_status,
    COUNT(*) AS matching_rows,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM query_lab_orders),
        2
    ) AS selectivity_percentage
FROM query_lab_orders
GROUP BY order_status
ORDER BY matching_rows;
```

The expected distribution from the generated dataset is:

```text
returned      1,000      1.00
cancelled     7,000      7.00
pending      12,000     12.00
delivered    80,000     80.00
```

This query calculates the actual percentage of records belonging to each status.

The query itself is a separate analytical query.

Its execution plan and performance should not be confused with the original customer ID lookup experiment.

---

## 41. Comparing Plans for Different Status Values

The following statements can be used to inspect optimizer estimates for each status.

### Returned orders

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

### Cancelled orders

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'cancelled';
```

### Pending orders

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'pending';
```

### Delivered orders

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'delivered';
```

To compare actual execution information, replace `EXPLAIN FORMAT=TREE` with `EXPLAIN ANALYZE`.

For example:

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'delivered';
```

The resulting plans can be compared using:

- Estimated rows.
- Actual rows.
- Estimated cost.
- Access method.
- Selected index.
- Operator timing.

This provides a practical way to investigate how selectivity influences optimizer decisions.

The exact plans should be observed rather than assumed.

---

## 42. Indexes Have Costs Too

Indexes can improve read performance, but they are not free.

Every additional index requires:

- Additional storage.
- Maintenance during inserts.
- Maintenance during deletes.
- Maintenance when indexed values are updated.
- Additional consideration during schema and workload design.

For example, when a new order is inserted:

```sql
INSERT INTO query_lab_orders (
    order_id,
    customer_id,
    order_status,
    order_date,
    order_value
)
VALUES (
    100001,
    500,
    'pending',
    '2025-12-01 10:00:00',
    1500.00
);
```

MySQL must maintain the table's primary key and any relevant secondary indexes.

If both experiment indexes are present:

```text
idx_order_status
idx_status_customer
```

the database must maintain both index structures.

Additional indexes can therefore increase write and storage overhead.

The project's experiments focused on read performance. Index storage overhead and write-performance changes were not measured.

It would be inaccurate to claim that the composite index improves every operation simply because it improved the tested read query.

---

## 43. Redundant Index Considerations

Consider the two indexes:

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

The composite index begins with the same leading column as the single-column index.

```text
Single index:
(order_status)

Composite index:
(order_status, customer_id)
```

The composite index can support ordinary lookups using the leading `order_status` column.

It can also provide `customer_id` for the tested query.

Therefore, maintaining both indexes may be unnecessary for some workloads.

However, the smaller single-column index could still have different storage or scanning characteristics for certain queries.

Whether it is redundant should be evaluated using:

- Actual workload.
- Execution plans.
- Index sizes.
- Read performance.
- Write overhead.
- Other query requirements.

In the isolated experiment, the single-column index was removed before evaluating the composite index so that the comparison would reflect the intended indexing stage.

The final manually verified state retained the composite experiment index without the single-column experiment index.

---

## 44. Factors That Can Influence Optimizer Decisions

The optimizer's decision can change when the database environment changes.

Important factors include:

### 44.1 Table size

A plan suitable for 1,000 rows may not be suitable for 100 million rows.

### 44.2 Data distribution

Rare and frequent values can produce different result cardinalities.

### 44.3 Available indexes

The presence or absence of suitable indexes changes the available access paths.

### 44.4 Index coverage

An index containing all required columns can avoid additional table-record access for a query.

### 44.5 Statistics

Updated statistics can change estimated row counts and costs.

### 44.6 Query structure

Joins, grouping, sorting, subqueries, and expressions introduce additional optimization considerations.

### 44.7 Database version and configuration

Optimizer behavior can change across database versions and configuration settings.

### 44.8 Estimated access cost

The optimizer compares the expected work of available strategies.

These factors explain why an execution plan should be inspected in the actual database environment rather than inferred only from the SQL statement.

---

## 45. Common Misconceptions

### Misconception 1: An index always makes a query faster

This is not guaranteed.

An index can be less attractive when many rows match or when additional record lookups are expensive.

### Misconception 2: The query returning fewer rows must be faster

A query returning only a few rows can still be expensive if it scans a large table to find them.

### Misconception 3: Estimated rows are always exact

Estimated rows are predictions.

They can differ from the actual execution result.

### Misconception 4: Estimated cost is measured in milliseconds

Optimizer cost is an internal estimate, not elapsed time.

### Misconception 5: More indexes are always better

Additional indexes consume storage and require maintenance.

### Misconception 6: A composite index can efficiently use every column independently

Ordinary composite-index lookup behavior is strongly influenced by column order and leading key prefixes.

### Misconception 7: A covering index covers every query

Coverage depends on the columns and expressions required by a particular query.

### Misconception 8: A full table scan is always a bad plan

A table scan can be appropriate when a large portion of the table is required or when index-based retrieval is estimated to be more expensive.

### Misconception 9: Accurate estimates guarantee the best plan

Accurate cardinality estimates are helpful, but the final decision also depends on the cost model and available alternatives.

### Misconception 10: One benchmark result applies to every database

Performance depends on the dataset, hardware, configuration, cache state, and workload.

---

## 46. Important Interview Questions

### Question 1: What is a query optimizer?

A query optimizer evaluates possible execution strategies and selects a plan intended to execute a query efficiently using available statistics, indexes, and estimated costs.

### Question 2: What is cardinality?

Cardinality can refer to the number of rows in a relation or result, or the number of distinct values in a column, depending on the context.

### Question 3: What is cardinality estimation?

Cardinality estimation is the process of predicting how many rows a query operation will produce before executing it.

### Question 4: What is the difference between estimated and actual cardinality?

Estimated cardinality is the optimizer's prediction, while actual cardinality is the number of rows observed during execution.

### Question 5: What is selectivity?

Selectivity is the proportion of total rows that satisfy a particular condition.

### Question 6: What was the selectivity of returned orders in this project?

The selectivity was 1%, because 1,000 out of 100,000 rows matched the condition.

### Question 7: Why are database statistics important?

Statistics help the optimizer estimate matching rows and compare the expected costs of different execution strategies.

### Question 8: What is a histogram?

A histogram describes the distribution of values in a column and can help the optimizer estimate the frequency of particular values.

### Question 9: What does ANALYZE TABLE do?

It updates key distribution statistics that MySQL can use for query optimization.

### Question 10: What is cost-based optimization?

It is an approach in which the optimizer estimates the relative costs of execution strategies and selects a plan with a favorable estimated cost.

### Question 11: Is optimizer cost the same as execution time?

No. Optimizer cost is an internal estimate, while execution time is measured during actual execution.

### Question 12: What is a composite index?

A composite index is an index containing multiple ordered key columns.

### Question 13: What is the leftmost-prefix principle?

It describes how a composite index can support ordinary lookups using its leading key column or consecutive leading key columns.

### Question 14: What is a covering index?

A covering index contains the column information required to satisfy a particular query through index access.

### Question 15: Why did the composite index help the project query?

It contained both `order_status` for filtering and `customer_id` for output, allowing the observed covering index lookup.

### Question 16: Why might MySQL choose a table scan even when an index exists?

If a large proportion of the table matches, the estimated cost of index-based retrieval may exceed the cost of scanning the table.

### Question 17: What was the baseline cardinality estimation error?

The baseline filter estimated 9,539 rows but actually produced 1,000 rows.

### Question 18: Did the indexed estimates match the actual result?

Yes, for the observed returned-order plans, both indexed stages estimated and produced 1,000 rows.

### Question 19: What was the lowest observed estimated cost?

The composite covering index plan had an estimated cost of 118.

### Question 20: What is the main lesson from the experiment?

The optimizer's decisions are influenced by data distribution, available indexes, row estimates, and expected access costs. The same logical query can therefore have different physical execution strategies.

---

## 47. Key Observations From the Project

### Observation 1: Data distribution was uneven

The generated dataset contained:

```text
80% delivered
12% pending
7% cancelled
1% returned
```

This provided different selectivity levels for comparison.

### Observation 2: The baseline cardinality estimate was inaccurate

The optimizer estimated 9,539 returned-order rows, while the actual result contained 1,000 rows.

### Observation 3: The indexed plans produced accurate estimates

Both the single-column and composite-index plans estimated 1,000 rows and produced 1,000 rows for the observed returned-order query.

### Observation 4: Estimated plan cost decreased

The observed estimated costs were:

```text
Baseline:         9,643
Single index:       350
Composite index:    118
```

### Observation 5: The composite index covered the query

The composite index contained both the filtering and requested output columns.

### Observation 6: Performance varied across status values

The relative client-side timing reduction differed between returned, cancelled, pending, and delivered orders.

### Observation 7: Estimated cost and actual timing are different

The project collected both execution-plan information and repeated client-side measurements.

These measurements answer different questions and should be interpreted separately.

---

## 48. Experiment Limitations

The optimizer and cardinality results should be interpreted within the following limitations.

### 48.1 Generated dataset

The experiment used 100,000 generated records rather than a production business database.

### 48.2 Controlled distribution

The status frequencies were intentionally designed and may not represent real-world distributions.

### 48.3 Limited repetitions

The automated timing experiment collected five measurements per query and indexing stage.

More repetitions could provide a more stable estimate of timing variability.

### 48.4 Cache conditions

Buffer pool and operating system cache states were not strictly controlled across every measurement.

### 48.5 Client-side overhead

Client-side timing can include communication, fetching, and driver overhead.

### 48.6 Environment dependency

Results can vary across MySQL versions, hardware, storage systems, and configurations.

### 48.7 Histogram experiment not measured

The optional histogram commands are included for learning but were not part of the recorded performance comparison.

### 48.8 Other status execution plans

Repeated timing measurements were collected for all four statuses, but the detailed manually reviewed execution-plan comparison was primarily performed for returned orders.

### 48.9 Write performance not measured

The experiment did not benchmark the effect of additional indexes on INSERT, UPDATE, or DELETE operations.

These limitations prevent the results from being generalized as universal performance guarantees.

---

## 49. Complete Optimizer Flow

The following diagram summarizes the concepts discussed in this document.

```text
                     SQL Query
                         |
                         v
                Query Understanding
                         |
                         v
               Identify Query Operations
                         |
                         v
                 Available Statistics
                         |
          +--------------+---------------+
          |              |               |
          v              v               v
     Table Size     Index Statistics   Histograms
          |              |               |
          +--------------+---------------+
                         |
                         v
                Estimate Cardinality
                         |
                         v
                 Estimate Selectivity
                         |
                         v
              Identify Possible Access Paths
                         |
          +--------------+---------------+
          |              |               |
          v              v               v
      Table Scan    Index Lookup   Covering Index
          |              |               |
          +--------------+---------------+
                         |
                         v
                 Estimate Plan Costs
                         |
                         v
                 Select Physical Plan
                         |
                         v
                    Execute Query
                         |
                         v
              Observe Actual Row Counts
                         |
                         v
             Compare Estimates and Results
```

This is a conceptual learning model.

Actual optimizer implementations can combine these operations, use different internal ordering, and evaluate additional factors.

---

## 50. Final Comparison

The returned-order experiment can be summarized as follows:

| Metric | Baseline | Single index | Composite index |
|---|---:|---:|---:|
| Total dataset rows | 100,000 | 100,000 | 100,000 |
| Actual matching rows | 1,000 | 1,000 | 1,000 |
| Selectivity | 1% | 1% | 1% |
| Estimated output rows | 9,539 | 1,000 | 1,000 |
| Estimated plan cost | 9,643 | 350 | 118 |
| Observed final operator time | 107 ms | 4.5 ms | 0.455 ms |
| Mean client-side time | 84.237 ms | 16.985 ms | 11.372 ms |
| Access method | Table scan | Index lookup | Covering index lookup |

The query remained unchanged:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The available physical structures changed:

```text
No experiment status index
          |
          v
Single-column index
          |
          v
Composite covering index
```

The observed execution strategy changed accordingly.

This comparison demonstrates the relationship between:

- Data distribution.
- Cardinality estimation.
- Selectivity.
- Index availability.
- Estimated cost.
- Physical execution strategy.
- Actual measured performance.

---

## 51. Conclusion

The query optimizer plays an important role in determining how a database executes a SQL query.

Instead of requiring the user to manually specify every physical operation, the optimizer evaluates available execution strategies using statistics, cardinality estimates, selectivity, indexes, and estimated costs.

In this project, the generated dataset contained 100,000 records with an intentionally uneven status distribution.

The returned-order query matched only 1,000 records, representing 1% of the table.

Without a suitable secondary index, MySQL performed a table scan and estimated 9,539 matching rows, while the actual result contained 1,000 rows.

After introducing a single-column index on `order_status`, the observed row estimate became 1,000 and the estimated plan cost decreased to 350.

After introducing a composite index on `order_status` and `customer_id`, MySQL used a covering index lookup with an observed estimated cost of 118.

The mean client-side execution time for returned orders decreased from approximately 84.237 milliseconds in the baseline to 16.985 milliseconds with the single-column index and 11.372 milliseconds with the composite index.

The experiment demonstrates that efficient query processing depends not only on the SQL statement itself but also on the available access structures, data distribution, statistical information, and optimizer estimates.

The main database engineering lesson is:

**Do not assume that a query is efficient simply because it returns a small result or uses an index. Inspect the execution plan, compare estimated and actual rows, measure performance, and evaluate the index against the real workload.**