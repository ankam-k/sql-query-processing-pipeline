# Logical vs Physical Query Plans

## 1. Introduction

When a SQL query is submitted to a database, the database needs to understand two different things:

- What data the user wants.
- How to retrieve that data efficiently.

These two concepts are represented through logical and physical query plans.

A logical query plan describes the operations required to produce the requested result.

A physical query plan describes the actual methods and operations used to retrieve and process the data.

Understanding the difference is important because two queries can have the same logical meaning but use completely different physical execution strategies.

In this project, the same SQL query was executed under three different indexing conditions to understand how MySQL changes its physical execution plan.

---

## 2. SQL Query Used in the Experiment

The following query is used throughout the indexing experiment:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The objective of this query is to retrieve the customer IDs associated with returned orders.

The query contains two important operations:

1. Filter records whose order status is `returned`.
2. Return only the `customer_id` column.

The SQL statement describes the expected result but does not explicitly instruct MySQL to use a particular index or access method.

MySQL is responsible for choosing an execution strategy based on the available indexes, statistics, and estimated costs.

---

## 3. What Is a Logical Query Plan?

A logical query plan represents the operations required to produce the result of a SQL query without specifying exactly how those operations will be physically performed.

Logical operations describe the meaning of a query.

Common logical operations include:

- Selection or filtering.
- Projection.
- Join.
- Aggregation.
- Sorting.
- Grouping.

For the project query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The logical operations are:

- Select records satisfying the condition.
- Project the requested column.

The logical plan focuses on what needs to happen rather than the specific storage access method.

---

## 4. Selection and Projection

Two important operations used in logical query plans are selection and projection.

### 4.1 Selection

Selection identifies rows that satisfy a particular condition.

In SQL, selection is commonly represented using the `WHERE` clause.

Example:

```sql
SELECT *
FROM query_lab_orders
WHERE order_status = 'returned';
```

The condition:

```sql
order_status = 'returned'
```

specifies which records should be included in the result.

In relational algebra, selection is represented using the Greek letter sigma:

```text
σ
```

The logical selection operation is:

```text
σ(order_status = 'returned')(query_lab_orders)
```

This means that only records satisfying the specified condition are selected.

### 4.2 Projection

Projection identifies the columns or expressions that should appear in the result.

Example:

```sql
SELECT customer_id
FROM query_lab_orders;
```

Only the `customer_id` column is requested.

In relational algebra, projection is represented using the Greek letter pi:

```text
π
```

The logical projection operation is:

```text
π(customer_id)(query_lab_orders)
```

Projection reduces the number of columns included in the result.

It does not necessarily reduce the number of rows.

---

## 5. Logical Plan for the Project Query

The project query combines selection and projection.

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The relational algebra representation is:

```text
π(customer_id)(
    σ(order_status = 'returned')(
        query_lab_orders
    )
)
```

The logical operations can be visualized as:

```text
              Projection
              customer_id
                   |
                   v
               Selection
       order_status = 'returned'
                   |
                   v
          query_lab_orders
```

The logical interpretation is:

1. Identify records satisfying the status condition.
2. Return the requested customer ID values.

This is a simplified educational representation of the query's logical operations.

It does not represent the exact internal implementation used by MySQL.

---

## 6. What Is a Physical Query Plan?

A physical query plan describes how the database performs the required operations.

Unlike a logical plan, a physical plan includes actual access methods and execution operators.

For example, the database may choose to:

- Scan an entire table.
- Perform an index lookup.
- Perform an index range scan.
- Read records using a primary key.
- Use a covering index.
- Perform a nested-loop join.
- Use a hash join when supported and applicable.
- Perform sorting using an appropriate execution strategy.

The physical plan depends on factors such as:

- Available indexes.
- Table statistics.
- Estimated number of matching rows.
- Data distribution.
- Estimated access costs.
- Required columns.
- Filtering conditions.
- Database version and optimizer behavior.

A physical plan is intended to produce the same requested result as the logical plan.

However, different physical plans can require significantly different amounts of work.

---

## 7. Difference Between Logical and Physical Plans

| Feature | Logical plan | Physical plan |
|---|---|---|
| Main purpose | Describe required operations | Describe execution methods |
| Focus | What to retrieve | How to retrieve it |
| Index details | Usually not specified | May include specific indexes |
| Storage access | Abstract | Concrete access methods |
| Example | Filter returned orders | Perform index lookup |
| Dependency on indexes | Not required to express meaning | Strongly influenced |
| Dependency on statistics | Not central to logical meaning | Important for optimization |
| Execution details | Conceptual | Operational |
| Performance impact | Defines required work logically | Determines actual access strategy |

For the project query:

**Logical meaning:**

```text
Filter returned orders
Return customer_id
```

**Possible physical strategies:**

```text
Strategy 1: Full table scan
Strategy 2: Secondary index lookup
Strategy 3: Covering composite index lookup
```

All three strategies are intended to satisfy the same query.

---

## 8. Relationship Between Logical and Physical Plans

The following diagram shows the conceptual relationship:

```text
                   SQL Query
                       |
                       v
                Query Validation
                       |
                       v
                Logical Operations
          Filter returned orders
          Project customer_id
                       |
                       v
                 Query Optimizer
                       |
          +------------+-------------+
          |            |             |
          v            v             v
      Table Scan   Index Lookup   Covering Index
          |            |             |
          +------------+-------------+
                       |
                       v
              Selected Physical Plan
                       |
                       v
                   Execution
                       |
                       v
                Query Result
```

The optimizer evaluates available alternatives and selects an execution strategy.

The exact internal implementation may differ, but this model helps explain the relationship between the logical meaning of a query and its physical execution.

---

## 9. Dataset Used in This Project

The experiment uses the following table:

```sql
CREATE TABLE query_lab_orders (
    order_id BIGINT PRIMARY KEY,
    customer_id BIGINT NOT NULL,
    order_status VARCHAR(30) NOT NULL,
    order_date DATETIME NOT NULL,
    order_value DECIMAL(12, 2) NOT NULL
);
```

The table contains 100,000 generated order records.

The generated status distribution is:

| Order status | Number of rows | Percentage |
|---|---:|---:|
| delivered | 80,000 | 80% |
| pending | 12,000 | 12% |
| cancelled | 7,000 | 7% |
| returned | 1,000 | 1% |
| **Total** | **100,000** | **100%** |

The status distribution was intentionally designed to contain both frequent and infrequent values.

This makes it useful for studying how data distribution influences query optimization.

The tested query requests only the 1,000 returned orders.

However, the number of matching rows does not automatically determine the number of rows or index entries MySQL must examine.

That depends on the selected physical execution plan.

---

## 10. Experiment 1: Baseline Without a Secondary Index

In the baseline experiment, no secondary index was available on the `order_status` column.

The query was:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The logical plan remained:

```text
Projection: customer_id
          |
Selection: order_status = 'returned'
          |
query_lab_orders
```

However, without a suitable secondary index, MySQL selected a full table scan.

### Conceptual physical plan

```text
             Return customer_id
                     |
                     v
             Filter matching rows
                     |
                     v
              Full table scan
                     |
                     v
               100,000 rows
```

The database reads the table and evaluates the filtering condition against the scanned records.

### Observed execution plan

The following plan was captured during the baseline experiment:

```text
-> Filter: (query_lab_orders.order_status = 'returned')
   (cost=9643 rows=9539)
   (actual time=0.375..107 rows=1000 loops=1)

    -> Table scan on query_lab_orders
       (cost=9643 rows=95392)
       (actual time=0.367..83.9 rows=100000 loops=1)
```

### Interpretation

The plan contains two important operators.

**Table scan**

```text
Table scan on query_lab_orders
```

This indicates that MySQL scanned the table.

The actual scan processed 100,000 rows.

**Filter**

```text
Filter: order_status = 'returned'
```

This indicates that the filtering condition was evaluated on the scanned records.

The filter returned 1,000 matching rows.

### Baseline summary

| Metric | Observed value |
|---|---:|
| Total table rows | 100,000 |
| Actual scanned rows | 100,000 |
| Matching rows | 1,000 |
| Estimated table scan rows | 95,392 |
| Estimated filter rows | 9,539 |
| Estimated plan cost | 9,643 |
| Access method | Full table scan |

The estimated row counts differ from the actual row counts.

This is because the optimizer estimates cardinality using available information rather than knowing the exact result of every condition in advance.

---

## 11. Why the Baseline Plan Required More Work

The query requested only 1% of the table.

However, without a suitable index, MySQL needed to examine the table to determine which records satisfied the condition.

The comparison is:

| Description | Number of rows |
|---|---:|
| Total records | 100,000 |
| Records scanned | 100,000 |
| Records returned | 1,000 |
| Nonmatching records | 99,000 |

This demonstrates an important difference between:

- Rows examined.
- Rows returned.

A query returning a small number of records is not necessarily inexpensive.

If the database must examine a large number of records to identify those matches, the query can still require substantial work.

The full table scan is not inherently incorrect. It is a valid physical execution strategy and can sometimes be preferable when a large proportion of the table is required.

In this particular experiment, the status index provided a more efficient access path for the returned-order query.

---

## 12. Experiment 2: Single-Column Index

The second experiment introduced a secondary index on the `order_status` column.

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

The SQL query remained unchanged:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The logical plan also remained unchanged:

```text
Projection: customer_id
          |
Selection: order_status = 'returned'
          |
query_lab_orders
```

However, the physical execution strategy changed.

### Conceptual physical plan

```text
             Return customer_id
                     |
                     v
           Retrieve matching records
                     |
                     v
              Index lookup
          idx_order_status
                     |
                     v
              Matching entries
```

Instead of scanning every table row, MySQL could use the index to locate entries associated with the value `returned`.

### Observed execution plan

```text
-> Index lookup on query_lab_orders
   using idx_order_status
   (order_status='returned')
   (cost=350 rows=1000)
   (actual time=0.497..4.5 rows=1000 loops=1)
```

### Interpretation

**Index lookup**

```text
Index lookup on query_lab_orders
```

This indicates that MySQL used an index-based access method.

**Index name**

```text
using idx_order_status
```

The selected index was the single-column status index.

**Lookup condition**

```text
order_status='returned'
```

MySQL used the equality condition to locate matching index entries.

**Actual rows**

```text
rows=1000
```

The index lookup produced 1,000 matching rows.

### Single-index summary

| Metric | Observed value |
|---|---:|
| Matching rows | 1,000 |
| Estimated matching rows | 1,000 |
| Estimated plan cost | 350 |
| Access method | Index lookup |
| Selected index | idx_order_status |
| Index key | order_status |

The estimated number of matching rows was equal to the actual number of rows for this observed plan.

---

## 13. How the Single-Column Index Changes Execution

A simplified representation of the index is:

```text
idx_order_status

cancelled  -> matching record references
delivered  -> matching record references
pending    -> matching record references
returned   -> matching record references
```

The database can navigate to the entries corresponding to `returned` rather than evaluating the status condition against every table row.

Conceptually:

```text
Search index for 'returned'
             |
             v
Locate matching index entries
             |
             v
Retrieve required record information
             |
             v
Return customer_id
```

The index contains the indexed status column and the information needed by the storage engine to identify corresponding records.

However, the query also requests:

```sql
customer_id
```

Since `customer_id` is not explicitly part of the single-column status index, MySQL may need to access the corresponding table records to obtain that value.

This is one reason a single-column index and a covering composite index can produce different physical execution costs.

The exact internal record access behavior depends on the storage engine and execution plan.

---

## 14. Experiment 3: Composite Covering Index

The third experiment introduced a composite index containing both columns required by the query.

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

The SQL query remained unchanged:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The logical plan still contained:

- Selection on `order_status`.
- Projection of `customer_id`.

However, the physical plan changed again.

### Conceptual physical plan

```text
               Return customer_id
                       |
                       v
            Covering index lookup
              idx_status_customer
                       |
                       v
               Matching entries
                       |
                       v
                 Index structure
```

The composite index contains:

- `order_status`, which is required for filtering.
- `customer_id`, which is required for the result.

This allows the index to cover the columns needed by the tested query.

### Observed execution plan

```text
-> Covering index lookup on query_lab_orders
   using idx_status_customer
   (order_status='returned')
   (cost=118 rows=1000)
   (actual time=0.0521..0.455 rows=1000 loops=1)
```

### Interpretation

**Covering index lookup**

```text
Covering index lookup on query_lab_orders
```

This indicates that MySQL can obtain the required values from the index for this query.

**Selected index**

```text
using idx_status_customer
```

MySQL selected the composite index.

**Lookup condition**

```text
order_status='returned'
```

The first indexed column is used to locate matching entries.

**Actual rows**

```text
rows=1000
```

The lookup produced the same number of matching rows as the previous experiments.

### Composite-index summary

| Metric | Observed value |
|---|---:|
| Matching rows | 1,000 |
| Estimated matching rows | 1,000 |
| Estimated plan cost | 118 |
| Access method | Covering index lookup |
| Selected index | idx_status_customer |
| Indexed columns | order_status, customer_id |

---

## 15. Understanding a Covering Index

A covering index is an index that contains all the column information needed to satisfy a particular query.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The query requires two columns.

| Column | Purpose |
|---|---|
| order_status | Filtering |
| customer_id | Result output |

The composite index is:

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

Both required columns are represented in the index.

A simplified representation is:

```text
(order_status, customer_id)

(cancelled, customer_001)
(cancelled, customer_002)
(delivered, customer_003)
(delivered, customer_004)
(pending, customer_005)
(returned, customer_006)
(returned, customer_007)
```

The values above are illustrative, not actual records from the generated dataset.

For the tested query, MySQL can:

1. Locate entries where `order_status` is `returned`.
2. Read the associated `customer_id` values from the index.
3. Produce the requested result.

The observed execution plan explicitly reported a covering index lookup.

This is important because the database can avoid retrieving additional table column data for this query through the normal noncovering access path.

Covering behavior is query-specific. An index that covers one query may not cover another query requiring additional columns.

---

## 16. Why the SQL Query Did Not Change

One of the most important observations from this project is that the SQL query remained exactly the same across all three experiments.

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

No changes were made to:

- The selected column.
- The filtering condition.
- The source table.
- The expected logical result.

Only the available indexing conditions changed.

### Experiment 1

```text
No secondary status index
```

### Experiment 2

```text
Single-column status index
```

### Experiment 3

```text
Composite covering index
```

The optimizer responded to the available access paths by selecting different physical plans.

This demonstrates that SQL is declarative.

A declarative query specifies the requested result rather than explicitly defining every step the database must perform.

The database is responsible for deciding how to produce that result.

---

## 17. Comparison of the Three Physical Plans

The following table compares the observed plans for returned orders.

| Feature | Baseline | Single index | Composite index |
|---|---|---|---|
| Logical query | Same | Same | Same |
| Filtering column | order_status | order_status | order_status |
| Output column | customer_id | customer_id | customer_id |
| Access method | Table scan | Index lookup | Covering index lookup |
| Selected index | None | idx_order_status | idx_status_customer |
| Estimated output rows | 9,539 | 1,000 | 1,000 |
| Actual output rows | 1,000 | 1,000 | 1,000 |
| Estimated plan cost | 9,643 | 350 | 118 |
| Observed final operator time | 107 ms | 4.5 ms | 0.455 ms |

The final operator time refers to the ending value shown in the observed `EXPLAIN ANALYZE` output for the corresponding plan.

These are individual observed execution-plan measurements, not averages across repeated executions.

The experiment demonstrates three distinct access strategies for the same logical query.

---

## 18. Visual Comparison of Physical Access Paths

### Baseline: Full table scan

```text
query_lab_orders
        |
        v
Scan 100,000 rows
        |
        v
Evaluate status condition
        |
        v
1,000 matching rows
        |
        v
Return customer_id
```

### Single-column index

```text
idx_order_status
        |
        v
Locate returned entries
        |
        v
1,000 matching entries
        |
        v
Retrieve required customer information
        |
        v
Return customer_id
```

### Composite covering index

```text
idx_status_customer
        |
        v
Locate returned entries
        |
        v
Read customer_id from index
        |
        v
1,000 matching entries
        |
        v
Return customer_id
```

These diagrams are simplified representations of the observed access paths.

They are intended to explain the difference in data access, not to reproduce every internal storage-engine operation.

---

## 19. Understanding Estimated Plan Cost

MySQL assigns estimated costs to execution plans.

In the observed experiment:

| Execution plan | Estimated cost |
|---|---:|
| Full table scan with filter | 9,643 |
| Single-index lookup | 350 |
| Composite covering index lookup | 118 |

The optimizer uses cost estimates to compare possible execution strategies.

Cost estimation can consider factors such as:

- Expected number of rows.
- Access method.
- Index traversal.
- Record retrieval.
- Estimated processing operations.

The estimated cost is not the same as elapsed execution time.

For example:

```text
cost=118
```

does not mean that the query takes 118 milliseconds.

It is an internal estimated cost value used by the optimizer.

Actual execution time must be measured separately.

The lower estimated cost of the covering index plan indicates that MySQL considered it less expensive for this particular query under the observed database conditions.

---

## 20. Estimated Rows vs Actual Rows

Query plans contain both estimated and actual row information when `EXPLAIN ANALYZE` is used.

### Baseline

```text
Estimated filter rows: 9,539
Actual filter rows: 1,000
```

### Single index

```text
Estimated rows: 1,000
Actual rows: 1,000
```

### Composite index

```text
Estimated rows: 1,000
Actual rows: 1,000
```

The comparison is:

| Plan | Estimated output rows | Actual output rows |
|---|---:|---:|
| Baseline | 9,539 | 1,000 |
| Single index | 1,000 | 1,000 |
| Composite index | 1,000 | 1,000 |

The baseline estimate was significantly higher than the actual result.

The indexed plans produced more accurate row estimates in this experiment.

Estimated rows help the optimizer compare execution strategies before the query is executed.

Actual rows show what happened when the query was executed.

A difference between estimated and actual rows is called cardinality estimation error.

Large estimation errors can influence execution-plan decisions, especially in complex queries involving multiple tables and joins.

---

## 21. Using EXPLAIN to Inspect a Physical Plan

MySQL provides the `EXPLAIN` statement to inspect how it intends to execute a query.

Example:

```sql
EXPLAIN
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Traditional `EXPLAIN` output can include fields such as:

| Field | Meaning |
|---|---|
| id | Query block identifier |
| select_type | Type of SELECT operation |
| table | Referenced table |
| type | Access method |
| possible_keys | Potential indexes |
| key | Selected index |
| key_len | Length of index key used |
| ref | Values or columns used for lookup |
| rows | Estimated rows examined |
| filtered | Estimated filtering percentage |
| Extra | Additional execution information |

Important access types include:

| Access type | General meaning |
|---|---|
| ALL | Full table scan |
| index | Full index scan |
| range | Index range access |
| ref | Lookup using a nonunique key or key prefix |
| eq_ref | Single matching row per preceding row combination using a unique lookup |
| const | Constant lookup producing at most one matching row |
| system | Special case of const access |

These access types describe how MySQL intends to access records.

They should be interpreted together with row estimates, filtering conditions, and other execution-plan information.

---

## 22. Using EXPLAIN FORMAT=TREE

MySQL also supports tree-form execution-plan output.

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Tree output presents the execution plan as a hierarchy of operators.

For example, a simplified baseline plan may appear as:

```text
-> Filter: order_status = 'returned'
    -> Table scan on query_lab_orders
```

A simplified indexed plan may appear as:

```text
-> Index lookup using idx_order_status
```

A simplified covering-index plan may appear as:

```text
-> Covering index lookup using idx_status_customer
```

Tree output is useful because it makes the relationships between execution operators easier to understand.

It helps identify:

- The selected access path.
- Filtering operators.
- Index usage.
- Estimated costs.
- Estimated row counts.

The exact output depends on the query, MySQL version, schema, statistics, and available indexes.

---

## 23. Using EXPLAIN ANALYZE

`EXPLAIN ANALYZE` executes the query and reports actual execution information.

Example:

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The output can include:

- Estimated costs.
- Estimated rows.
- Actual rows.
- Actual timing.
- Number of loops.
- Physical execution operators.

Consider the observed covering-index plan:

```text
-> Covering index lookup on query_lab_orders
   using idx_status_customer
   (order_status='returned')
   (cost=118 rows=1000)
   (actual time=0.0521..0.455 rows=1000 loops=1)
```

### Understanding the fields

**Estimated cost**

```text
cost=118
```

The optimizer's estimated cost for the operator.

**Estimated rows**

```text
rows=1000
```

The optimizer expected the operator to produce 1,000 rows.

**Actual timing**

```text
actual time=0.0521..0.455
```

The approximate time to produce the first row and all rows for this operator, reported in milliseconds.

**Actual rows**

```text
rows=1000
```

The operator produced 1,000 rows.

**Loops**

```text
loops=1
```

The operator was executed once.

`EXPLAIN ANALYZE` is useful because it allows estimated behavior to be compared with actual execution.

Unlike ordinary `EXPLAIN`, it runs the statement. Therefore, it should be used carefully with statements that modify data.

---

## 24. Reproducing the Baseline Experiment

The following commands can be used to inspect the baseline plan.

```sql
USE sql_query_lab;
```

Remove experiment indexes if they exist:

```sql
DROP INDEX idx_order_status
ON query_lab_orders;
```

```sql
DROP INDEX idx_status_customer
ON query_lab_orders;
```

If an index does not exist, the corresponding `DROP INDEX` statement may return an error. This does not mean the experiment cannot continue, but the actual index state should be verified.

Inspect available indexes:

```sql
SHOW INDEX FROM query_lab_orders;
```

Refresh table statistics:

```sql
ANALYZE TABLE query_lab_orders;
```

Inspect the estimated execution plan:

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Inspect the actual execution plan:

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

For a clean baseline comparison, neither experiment secondary index should be available.

The primary key on `order_id` remains part of the table definition.

---

## 25. Reproducing the Single-Index Experiment

Create the single-column index:

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

Refresh statistics:

```sql
ANALYZE TABLE query_lab_orders;
```

Verify the index:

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

The observed single-index experiment selected:

```text
Index lookup using idx_order_status
```

For an isolated single-index comparison, the composite experiment index should not be present.

Otherwise, MySQL may choose the composite index instead.

---

## 26. Reproducing the Composite-Index Experiment

Remove the single-column experiment index:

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

The observed composite-index experiment selected:

```text
Covering index lookup using idx_status_customer
```

For the tested query, the composite index contains both the filtering column and the requested output column.

---

## 27. Why the Best Physical Plan Can Change

The optimizer does not necessarily choose the same access strategy for every query.

For example, consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

Only 1% of the dataset matches this condition.

An index lookup is a useful strategy because the matching entries represent a small portion of the dataset.

Now consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'delivered';
```

This condition matches 80% of the generated records.

The optimizer must consider the cost of retrieving a much larger number of entries.

Depending on the available indexes and estimated costs, a table scan or another access method may become competitive.

The best physical plan depends on factors including:

- The number of matching records.
- The number of required columns.
- Whether the index covers the query.
- The estimated cost of accessing table records.
- The size and structure of the index.
- Available statistics.
- Data distribution.

An index does not guarantee that MySQL will always choose it.

The optimizer selects a plan based on its estimates of the available alternatives.

---

## 28. Physical Plans for Queries With Additional Columns

Consider the original query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The composite index contains both required columns:

```sql
(order_status, customer_id)
```

Therefore, the index can cover the query.

Now consider:

```sql
SELECT customer_id, order_value
FROM query_lab_orders
WHERE order_status = 'returned';
```

The query now also requires:

```sql
order_value
```

The existing composite index does not explicitly include this column.

The index may still be useful for locating matching orders, but it may no longer cover all required output values.

A possible alternative index is:

```sql
CREATE INDEX idx_status_customer_value
ON query_lab_orders(order_status, customer_id, order_value);
```

Such an index could cover the modified query.

However, adding more columns to an index also increases its storage and maintenance requirements.

The actual benefit should be verified using execution plans and controlled measurements.

This example demonstrates that covering indexes are specific to the columns required by a query.

---

## 29. Logical and Physical Plans in Joins

The difference between logical and physical plans becomes even more important when multiple tables are involved.

Consider a hypothetical query:

```sql
SELECT o.order_id, c.customer_name
FROM orders AS o
JOIN customers AS c
ON o.customer_id = c.customer_id;
```

The logical plan describes the join between the two relations.

```text
Projection
order_id, customer_name
          |
          v
Logical Join
          |
     +----+----+
     |         |
     v         v
  orders    customers
```

However, the database can consider different physical join methods.

### Nested-loop join

```text
Read outer records
        |
        v
Find matching inner records
        |
        v
Produce joined rows
```

### Hash join

```text
Build hash structure
        |
        v
Probe matching values
        |
        v
Produce joined rows
```

### Sort-based join

```text
Sort relevant inputs
        |
        v
Match compatible ordered values
        |
        v
Produce joined rows
```

The availability of physical join methods depends on the database engine, version, query structure, and optimizer decisions.

These examples are theoretical illustrations and were not measured in the project's indexing experiment.

They demonstrate that one logical join can potentially be implemented through different physical strategies.

---

## 30. Advantages of Studying Physical Query Plans

Understanding physical plans helps identify why a query is slow or expensive.

It allows a developer or data analyst to investigate:

- Whether a table scan is being performed.
- Whether an expected index is being used.
- Whether an index is covering the query.
- Whether estimated rows differ from actual rows.
- Whether excessive filtering occurs after data access.
- Whether a large number of records are examined.
- Whether a different index design should be considered.

Instead of assuming that a query is efficient because it returns a small result, the execution plan provides evidence about how the database retrieves that result.

This makes query optimization a measurable engineering process rather than a guess.

---

## 31. Limitations of the Experiment

The experiment provides useful observations, but the results should be interpreted within its limitations.

### 31.1 Dataset size

The experiment uses 100,000 generated records.

A production database may contain millions or billions of records.

The same index design can behave differently at a larger scale.

### 31.2 Synthetic data

The data was generated using a controlled distribution.

Real business datasets may contain:

- Changing distributions.
- Skewed customer activity.
- Seasonal patterns.
- Missing or inconsistent values.
- Complex relationships.

### 31.3 Database caching

Repeated executions can benefit from cached data and index pages.

This can affect measured execution times.

### 31.4 Environment dependency

Execution plans and timings can vary based on:

- MySQL version.
- Available memory.
- CPU performance.
- Storage characteristics.
- Database configuration.
- Concurrent workload.

### 31.5 Read-focused experiment

The experiment focuses on a read query.

It does not measure the additional cost of maintaining indexes during:

- INSERT operations.
- UPDATE operations.
- DELETE operations.

### 31.6 Query-specific results

The covering index was effective for the tested query.

It should not automatically be considered the best index for every query involving the table.

Index design should consider the overall workload.

---

## 32. Key Interview Questions

### Question 1: What is a logical query plan?

A logical query plan describes the operations required to produce the requested result without specifying the exact physical access methods.

### Question 2: What is a physical query plan?

A physical query plan describes the actual execution operators and access methods used to retrieve and process data.

### Question 3: What is the difference between selection and projection?

Selection filters rows according to a condition, while projection specifies which columns or expressions should appear in the result.

### Question 4: Can the same SQL query have different physical plans?

Yes. The physical plan can change depending on available indexes, statistics, data distribution, estimated costs, and other optimizer considerations.

### Question 5: What is a full table scan?

A full table scan is an access method in which the database reads the table's records to identify the required data.

### Question 6: What is an index lookup?

An index lookup is an access method in which the database uses an index to locate matching entries instead of scanning every table row.

### Question 7: What is a covering index?

A covering index contains all the column information required to satisfy a particular query through index access.

### Question 8: Does a lower estimated cost mean a lower execution time?

Not necessarily. Estimated cost is an internal optimizer estimate, while execution time is an actual measurement.

### Question 9: What is the difference between EXPLAIN and EXPLAIN ANALYZE?

`EXPLAIN` reports the intended execution plan and estimates. `EXPLAIN ANALYZE` executes the statement and reports actual execution information.

### Question 10: Why did the composite index produce a covering lookup in this project?

The composite index contained both `order_status`, which was used for filtering, and `customer_id`, which was requested in the result.

### Question 11: Does MySQL always use an available index?

No. MySQL may choose another access strategy if the estimated cost of using the index is not favorable.

### Question 12: Why did the logical plan remain unchanged while the physical plan changed?

The SQL query requested the same result in every experiment. Only the available indexes changed, allowing MySQL to select different physical execution strategies.

---

## 33. Key Observations From the Project

The project produced the following important observations.

### Observation 1: The baseline required a table scan

Without a secondary index on the filtering column, MySQL scanned the table and evaluated the status condition.

The scan processed 100,000 records and returned 1,000 matching rows.

### Observation 2: The single-column index changed the access method

After introducing the status index, MySQL used an index lookup to locate matching records.

The observed estimated plan cost decreased from 9,643 to 350.

### Observation 3: The composite index produced a covering access path

After introducing the composite index, MySQL used a covering index lookup.

The observed estimated plan cost decreased further to 118.

### Observation 4: The logical meaning remained the same

All three experiments used the same SQL statement and requested the same customer ID values.

### Observation 5: Physical access strategy influences performance

The three observed plans had different access methods, estimated costs, and execution timings.

This demonstrates why examining physical execution plans is important when investigating query performance.

---

## 34. Final Comparison

| Metric | Baseline | Single index | Composite index |
|---|---:|---:|---:|
| Dataset rows | 100,000 | 100,000 | 100,000 |
| Matching rows | 1,000 | 1,000 | 1,000 |
| Estimated output rows | 9,539 | 1,000 | 1,000 |
| Estimated plan cost | 9,643 | 350 | 118 |
| Observed operator time | 107 ms | 4.5 ms | 0.455 ms |
| Access method | Table scan | Index lookup | Covering index lookup |
| Required columns covered by experiment index | No | No | Yes |

The observed estimated plan costs decreased as follows:

```text
Baseline:
9,643
   |
   v
Single-column index:
350
   |
   v
Composite covering index:
118
```

The observed execution-plan timings decreased as follows:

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

These values represent the captured execution plans for returned orders.

They are not universal benchmarks and should be distinguished from the repeated client-side timing measurements documented separately in the experiment findings.

---

## 35. Conclusion

A logical query plan explains what operations are required to produce a result.

A physical query plan explains how those operations are performed.

In this project, the query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

retained the same logical meaning throughout the experiment.

However, MySQL selected three different physical access strategies depending on the available indexes:

1. Full table scan.
2. Single-column index lookup.
3. Composite covering index lookup.

The baseline plan scanned the entire table and applied a filter.

The single-column index allowed MySQL to locate matching status entries more directly.

The composite index contained both the filtering and output columns, allowing MySQL to use a covering index lookup for the tested query.

The observed estimated plan cost decreased from 9,643 in the baseline to 350 with the single-column index and 118 with the composite index.

The experiment demonstrates an important database engineering principle:

The logical meaning of a SQL query can remain unchanged while its physical execution strategy changes significantly.

Understanding this distinction makes it possible to analyze query performance using evidence from execution plans rather than relying only on the appearance or simplicity of a SQL statement.