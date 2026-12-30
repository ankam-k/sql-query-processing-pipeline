# From SQL Text to Execution: Inside the Database Query Processing Pipeline

## 1. Introduction

SQL (Structured Query Language) is a declarative programming language used to interact with relational databases.

When we write a SQL query, we specify what data we want rather than describing exactly how the database should retrieve it.

However, internally, the database performs multiple operations before returning the requested result.

These operations include:

- Lexical analysis
- Parsing
- Semantic analysis
- Query rewriting
- Logical query representation
- Query optimization
- Physical execution plan generation
- Query execution
- Data retrieval
- Result delivery

Understanding these stages helps us understand how databases process SQL queries and why different execution strategies can produce different performance results.

This project demonstrates the query processing pipeline using MySQL 8.0, Python, and a synthetic dataset containing 100,000 order records.

---

## 2. Objective

The main objectives of this project are:

- Understand what happens internally when a SQL query is executed.
- Understand how databases interpret SQL statements.
- Differentiate between logical and physical execution plans.
- Understand the role of the query optimizer.
- Investigate cardinality estimation and predicate selectivity.
- Compare full table scans and index-based access.
- Understand single-column and composite indexes.
- Investigate covering indexes.
- Analyze estimated and actual execution plans.
- Compare query performance using practical experiments.

---

## 3. Technologies Used

| Technology | Purpose |
|---|---|
| MySQL 8.0 | Relational database management system |
| InnoDB | Database storage engine |
| SQL | Database queries and experiments |
| Python | Data generation and experiment automation |
| MySQL Connector Python | Python-to-MySQL connection |
| PowerShell | Script execution |
| Git | Version control |
| GitHub | Project documentation and repository hosting |
| Markdown | Technical documentation |

---

## 4. Experimental Database

The project uses a synthetic order management dataset stored in a table named `query_lab_orders`.

### Table structure

```sql
CREATE TABLE query_lab_orders (
    order_id BIGINT PRIMARY KEY,
    customer_id BIGINT NOT NULL,
    order_status VARCHAR(30) NOT NULL,
    order_date DATETIME NOT NULL,
    order_value DECIMAL(12,2) NOT NULL
);
```

### Column description

| Column | Data type | Description |
|---|---|---|
| order_id | BIGINT | Unique identifier for each order |
| customer_id | BIGINT | Identifier of the customer |
| order_status | VARCHAR(30) | Status of the order |
| order_date | DATETIME | Date and time of the order |
| order_value | DECIMAL(12,2) | Monetary value of the order |

### Dataset distribution

The synthetic dataset contains 100,000 records with an intentionally uneven distribution.

| Order status | Number of records | Percentage |
|---|---:|---:|
| Delivered | 80,000 | 80% |
| Pending | 12,000 | 12% |
| Cancelled | 7,000 | 7% |
| Returned | 1,000 | 1% |
| **Total** | **100,000** | **100%** |

This distribution allows us to investigate how databases behave when different proportions of records satisfy a filtering condition.

---

## 5. Example SQL Query

The following query is used throughout the project:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The objective is to retrieve the customer IDs associated with returned orders.

The table contains 100,000 orders, but only 1,000 orders satisfy this condition.

The database must determine an appropriate way to retrieve those records.

Possible strategies include:

- Scanning the entire table.
- Searching a single-column index.
- Searching a composite index.
- Retrieving the requested columns directly from a covering index.

The query remains unchanged throughout the main experiment while the available indexes change.

---

## 6. SQL Query Processing Pipeline

The following diagram represents a simplified conceptual query processing pipeline.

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
          Semantic Analysis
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

This diagram is a conceptual model. The actual internal implementation of MySQL may combine or organize these operations differently.

---

## 7. Lexical Analysis

Lexical analysis identifies the meaningful components of a SQL statement.

Consider the following query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The database recognizes individual tokens such as keywords, identifiers, operators, and literal values.

### Token representation

| Token | Category |
|---|---|
| SELECT | Keyword |
| customer_id | Identifier |
| FROM | Keyword |
| query_lab_orders | Identifier |
| WHERE | Keyword |
| order_status | Identifier |
| = | Comparison operator |
| 'returned' | String literal |

Lexical analysis helps identify the individual components that form the SQL statement.

### Simple analogy

Consider the sentence:

```text
Ravi purchased a laptop.
```

The sentence contains individual words with different roles.

Similarly, a SQL statement contains meaningful tokens that must be identified before its structure can be interpreted.

---

## 8. Parsing

Parsing checks whether the SQL statement follows valid grammatical rules.

The parser identifies the relationship between different components of the query.

### Example query

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

### Conceptual representation

```text
SELECT Statement
|
|-- Projection
|   |-- customer_id
|
|-- Source
|   |-- query_lab_orders
|
|-- Predicate
    |-- Equality
        |-- order_status
        |-- 'returned'
```

This representation illustrates the structure of the query. It is not an exact representation of MySQL's internal parser.

### Example of a syntax error

```sql
SELEC customer_id
FROM query_lab_orders;
```

The keyword `SELECT` is misspelled.

The database cannot successfully interpret the statement according to the expected SQL grammar.

### Another syntax error

```sql
SELECT customer_id
FROM
WHERE order_status = 'returned';
```

The source table is missing.

The statement is incomplete and produces a syntax error.

Parsing helps identify such grammatical problems before normal query optimization and execution.

---

## 9. Semantic Analysis

Semantic analysis checks whether the query is meaningful within the database context.

A SQL statement can be grammatically correct but still refer to invalid database objects.

### Example

```sql
SELECT customer_name
FROM query_lab_orders;
```

The SQL grammar is valid.

However, the experimental table does not contain a column named `customer_name`.

The database therefore cannot resolve the requested identifier.

### Semantic validation includes

- Checking whether the referenced database exists.
- Checking whether the table exists.
- Resolving column names.
- Resolving table aliases.
- Identifying ambiguous references.
- Checking relevant data types.
- Checking user privileges.
- Validating expressions.

### Syntax vs semantics

| Feature | Parsing | Semantic analysis |
|---|---|---|
| Purpose | Checks grammatical structure | Checks meaning and references |
| Example error | Misspelled SELECT | Unknown column |
| Main question | Is the query written correctly? | Does the query make sense? |

### Name resolution

```sql
SELECT o.customer_id
FROM query_lab_orders AS o
WHERE o.order_status = 'returned';
```

Here:

- `o` is a table alias.
- `o.customer_id` refers to the customer_id column.
- `o.order_status` refers to the order_status column.

Aliases help identify the source of a column, particularly when queries involve multiple tables.

---

## 10. Query Rewriting

After interpreting the query, the database may transform it into an equivalent representation that is easier to optimize or execute.

The transformed query must preserve the intended result.

Possible transformations include:

- Simplifying expressions.
- Constant propagation.
- Predicate simplification.
- Transforming eligible subqueries.
- Removing unnecessary operations.

### Example of constant propagation

```sql
SELECT *
FROM query_lab_orders
WHERE customer_id = 100
AND customer_id > 50;
```

Since customer_id is already equal to 100, the second condition is logically redundant.

An optimizer may simplify such expressions when appropriate.

### Example of an unnecessary condition

```sql
SELECT *
FROM query_lab_orders
WHERE order_value > 100
AND 1 = 1;
```

The expression `1 = 1` is always true.

The database may simplify the condition during optimization.

Query rewriting helps create equivalent representations that can be more efficient to process.

---

## 11. Logical Query Representation

A logical query representation describes the operations required to produce the result.

It focuses on what operations are necessary rather than specifying the exact physical algorithm.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The logical operations are:

1. Access the query_lab_orders relation.
2. Select records where order_status is returned.
3. Produce customer_id values.

### Conceptual logical plan

```text
Projection: customer_id
          |
Selection: order_status = 'returned'
          |
Relation: query_lab_orders
```

### Relational algebra representation

```text
π customer_id
(
    σ order_status = 'returned'
    (query_lab_orders)
)
```

Where:

- `σ` represents selection.
- `π` represents projection.

### Selection

Selection identifies rows satisfying a condition.

```text
σ order_status = 'returned' (query_lab_orders)
```

### Projection

Projection identifies the required columns.

```text
π customer_id (query_lab_orders)
```

The logical representation does not specify whether the database should use a table scan or an index.

That decision belongs to physical planning and optimization.

---

## 12. Query Optimizer

The query optimizer is responsible for determining an execution strategy.

A database can often retrieve the same information through multiple physical methods.

For example:

- Full table scan.
- Secondary index lookup.
- Composite index lookup.
- Covering index lookup.

The optimizer estimates the cost of relevant alternatives and selects a plan.

### Factors considered by the optimizer

- Available indexes.
- Estimated row counts.
- Data distribution.
- Predicate selectivity.
- Index statistics.
- Required output columns.
- Estimated access costs.
- Join conditions and ordering requirements, when applicable.

MySQL uses cost-based optimization for important execution-plan decisions.

The optimizer does not need to fully execute every possible strategy before choosing one.

Instead, it uses available information to estimate the work associated with different plans.

### Simple analogy

Suppose a student needs to find a particular topic in a 500-page book.

There are two possible approaches:

1. Read every page.
2. Use the index at the back of the book.

The second approach may require less work.

Similarly, a database optimizer considers whether an index can reduce the work needed to retrieve data.

---

## 13. Cardinality

Cardinality refers to the number of rows associated with an operation or result.

Consider the experiment query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The actual result contains 1,000 rows.

Therefore, the actual result cardinality is 1,000.

The optimizer also estimates how many rows are likely to satisfy conditions.

These estimates are called estimated cardinalities.

### Estimated vs actual cardinality

In the baseline experiment:

| Metric | Value |
|---|---:|
| Total table rows | 100,000 |
| Estimated matching rows | 9,539 |
| Actual matching rows | 1,000 |
| Absolute difference | 8,539 |

The optimizer estimated considerably more matching rows than were actually returned.

### Relative estimation error

The relative estimation error can be calculated using:

```text
Absolute estimation error / Actual rows × 100
```

For the baseline:

```text
|9539 - 1000| / 1000 × 100
= 853.9%
```

The estimated matching-row count was approximately 853.9% higher than the actual count.

This demonstrates that optimizer estimates can differ from observed values.

It does not mean that every table scan has inaccurate cardinality estimates.

---

## 14. Selectivity

In this project, predicate selectivity refers to the proportion of rows satisfying a filtering condition.

### Formula

```text
Selectivity = Matching rows / Total rows
```

### Example: Returned orders

```text
Matching rows = 1,000
Total rows = 100,000

Selectivity = 1000 / 100000
            = 0.01
            = 1%
```

Only 1% of the dataset satisfies the returned-order condition.

### Selectivity comparison

| Order status | Matching rows | Selectivity |
|---|---:|---:|
| Returned | 1,000 | 1% |
| Cancelled | 7,000 | 7% |
| Pending | 12,000 | 12% |
| Delivered | 80,000 | 80% |

The dataset intentionally contains both rare and common values.

### Rare value

```sql
WHERE order_status = 'returned'
```

Matches 1% of the records.

### Common value

```sql
WHERE order_status = 'delivered'
```

Matches 80% of the records.

An appropriate index can potentially reduce unnecessary work when only a small proportion of records match.

When most records match, the advantage of an index may decrease because a large amount of data still needs to be retrieved.

The actual usefulness depends on the query, index structure, and optimizer estimates.

---

## 15. Database Statistics

The optimizer relies on available statistics to estimate the amount of data associated with different operations.

For InnoDB tables, index statistics provide information that helps estimate row counts and access costs.

These statistics are estimates rather than guaranteed exact values.

They may be influenced by:

- Data distribution.
- Sampling.
- Changes in table contents.
- Available indexes.
- Statistics collection methods.

### Refreshing statistics

```sql
ANALYZE TABLE query_lab_orders;
```

This command updates relevant table and index statistics.

In this project, the automated experiment refreshes statistics after changing the index configuration.

Refreshing statistics does not guarantee perfect cardinality estimates.

### Optional histogram extension

MySQL also supports column histograms.

Example:

```sql
ANALYZE TABLE query_lab_orders
UPDATE HISTOGRAM ON order_status
WITH 10 BUCKETS;
```

Histograms may provide additional information about data distribution in appropriate situations.

This command is an optional extension and was not part of the completed core experiment.

---

## 16. Physical Execution Plan

A physical execution plan describes how the database intends to perform the operations required by the logical query.

For the experiment query, three configurations were tested:

1. Baseline without a secondary index.
2. Single-column index.
3. Composite covering index.

All three configurations use the same SQL statement.

However, the observed physical execution strategies differ.

### Logical plan vs physical plan

| Logical plan | Physical plan |
|---|---|
| Describes required operations | Describes execution strategy |
| Focuses on what is needed | Focuses on how it is performed |
| Selection and projection | Table scan or index access |
| Independent of a specific access method | Uses a particular access method |

Understanding this distinction is important when analyzing SQL performance.

---

## 17. Experiment 1: Full Table Scan

In the baseline experiment, no secondary index on order_status was available.

The optimizer selected a full table scan.

### Query

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

### Conceptual execution

```text
Read table records
        |
Evaluate order_status
        |
Discard nonmatching rows
        |
Return customer_id
```

### Observed baseline results

| Metric | Value |
|---|---:|
| Total rows | 100,000 |
| Rows scanned | 100,000 |
| Matching rows | 1,000 |
| Nonmatching rows | 99,000 |
| Estimated matching rows | 9,539 |
| Estimated cost | 9,643 |
| Average client-side elapsed time | 84.24 ms |

The database examined the table records and applied the filtering condition.

The baseline provides a reference point for comparing the effect of indexes.

---

## 18. Experiment 2: Single-Column Index

A single-column index was created on order_status.

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

The index allows MySQL to locate entries associated with the requested status.

### Conceptual execution

```text
Search order_status index
          |
Locate matching index entries
          |
Retrieve customer_id values
          |
Return results
```

InnoDB secondary indexes contain the primary key value.

However, customer_id is not the primary key in this experiment and is not explicitly included in the single-column index.

MySQL generally needs additional clustered-record access to retrieve customer_id.

### Observed results

| Metric | Value |
|---|---:|
| Estimated matching rows | 1,000 |
| Actual matching rows | 1,000 |
| Estimated cost | 350 |
| Selected index | idx_order_status |
| Average client-side elapsed time | 16.98 ms |

The single-column index reduced the estimated cost and observed average elapsed time compared with the baseline.

---

## 19. Experiment 3: Composite Covering Index

A composite index was created on order_status and customer_id.

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

This index contains:

- order_status: Required for filtering.
- customer_id: Required for output.

### Conceptual execution

```text
Search composite index
          |
Locate matching status entries
          |
Read customer_id from index
          |
Return results
```

Because the index contains all columns required by the query, it can act as a covering index.

The observed traditional EXPLAIN output reported:

```text
Using index
```

This indicates that the query could be satisfied using the index without additional clustered-record retrieval for the requested columns.

### Observed results

| Metric | Value |
|---|---:|
| Estimated matching rows | 1,000 |
| Actual matching rows | 1,000 |
| Estimated cost | 118 |
| Selected index | idx_status_customer |
| Covering index | Yes |
| Average client-side elapsed time | 11.37 ms |

The composite index produced the lowest observed average elapsed time among the three tested configurations for returned orders.

---

## 20. Composite Index Column Order

The following composite index was used:

```sql
CREATE INDEX idx_status_customer
ON query_lab_orders(order_status, customer_id);
```

The order of columns is important.

```text
(order_status, customer_id)
```

The leading column is order_status.

This supports the filtering condition:

```sql
WHERE order_status = 'returned'
```

The second column provides the requested output:

```sql
SELECT customer_id
```

Composite indexes follow leftmost-prefix behavior for ordinary lookup use.

An index on:

```text
(order_status, customer_id)
```

should not be assumed to provide the same ordinary lookup capability for a condition using only customer_id.

Index column order should be selected according to expected query patterns.

---

## 21. Covering Index

A covering index contains all the columns required to satisfy a particular query.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The query requires:

- order_status for filtering.
- customer_id for output.

The composite index contains both columns.

Therefore, it can cover this query.

Now consider:

```sql
SELECT customer_id, order_value
FROM query_lab_orders
WHERE order_status = 'returned';
```

The existing composite index does not explicitly contain order_value.

Additional record retrieval may be required.

A covering index is therefore not a universal property of an index. It depends on the relationship between the query and the indexed columns.

---

## 22. Estimated Cost

Estimated cost is an internal representation of the expected work associated with an execution operation.

Depending on the operation, the cost model may account for:

- Row processing.
- Data access.
- Index access.
- Estimated row counts.
- Additional record retrieval.

### Observed estimated costs

| Execution strategy | Estimated cost |
|---|---:|
| Full table scan | 9,643 |
| Single-column index | 350 |
| Composite covering index | 118 |

These values are optimizer estimates.

They are not measured execution times.

For example, a cost of 118 does not mean that the query takes 118 milliseconds.

Estimated costs are useful for understanding relative optimizer decisions, while measured execution behavior requires actual execution analysis.

---

## 23. Understanding EXPLAIN

EXPLAIN provides information about how MySQL expects to execute a query.

### Example

```sql
EXPLAIN
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

EXPLAIN does not normally execute the SELECT statement to retrieve its result.

Instead, it provides estimated execution information.

### Important EXPLAIN fields

| Field | Description |
|---|---|
| id | Query block identifier |
| select_type | Type of SELECT operation |
| table | Table being accessed |
| type | Access method |
| possible_keys | Candidate indexes |
| key | Selected index |
| key_len | Length of the selected key portion |
| ref | Values or columns compared with the index |
| rows | Estimated rows examined |
| filtered | Estimated filtering percentage |
| Extra | Additional execution information |

### Common access methods

| Access type | Meaning |
|---|---|
| ALL | Full table scan |
| index | Full index scan |
| range | Index range access |
| ref | Lookup using a nonunique key or nonunique prefix |
| eq_ref | Single-row lookup using an appropriate unique key |
| const | Constant or primary/unique-key lookup in applicable cases |

These access methods describe different ways MySQL can access data.

They should not be treated as a universal ranking because actual performance depends on the query and workload.

---

## 24. EXPLAIN FORMAT=TREE

MySQL also supports a tree representation of the estimated execution plan.

```sql
EXPLAIN FORMAT=TREE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The tree format helps visualize the relationship between execution operations.

### Conceptual baseline plan

```text
Filter: order_status = 'returned'
    |
    +-- Table scan on query_lab_orders
```

### Conceptual single-index plan

```text
Index lookup on query_lab_orders
using idx_order_status
```

### Conceptual covering-index plan

```text
Covering index lookup on query_lab_orders
using idx_status_customer
```

These are simplified conceptual representations. The actual output is generated by MySQL.

---

## 25. Understanding EXPLAIN ANALYZE

EXPLAIN ANALYZE executes the query and reports actual iterator-level information.

### Example

```sql
EXPLAIN ANALYZE
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

It can provide information about:

- Estimated cost.
- Estimated rows.
- Actual rows.
- Actual iterator timing.
- Number of iterator loops.
- Execution operations.

### EXPLAIN vs EXPLAIN ANALYZE

| Feature | EXPLAIN | EXPLAIN ANALYZE |
|---|---|---|
| Provides estimated plan | Yes | Yes |
| Executes the SELECT | No | Yes |
| Provides actual row counts | No | Yes |
| Provides observed iterator timing | No | Yes |
| Helps compare estimates and actuals | Limited | Yes |

### Example observed covering-index plan

```text
Covering index lookup on query_lab_orders
using idx_status_customer
(order_status='returned')

Estimated cost: 118
Estimated rows: 1000
Actual rows: 1000
```

EXPLAIN ANALYZE is particularly useful when estimated row counts differ significantly from actual row counts.

Because it executes the query, expensive statements should be analyzed with appropriate caution.

---

## 26. Execution Engine

The execution engine carries out the selected physical execution plan.

Depending on the query and selected plan, it may perform operations such as:

- Requesting table records.
- Traversing indexes.
- Evaluating filtering conditions.
- Retrieving required columns.
- Performing sorting operations.
- Performing aggregation.
- Combining rows from joins.
- Passing records to the result pipeline.

For the core experiment, the execution engine performs the selected access strategy and produces customer_id values for matching orders.

MySQL can expose iterator-level execution information through EXPLAIN ANALYZE.

---

## 27. Storage Engine

The storage engine manages how data and indexes are stored and accessed.

This project uses InnoDB.

Important responsibilities of InnoDB include:

- Persistent table storage.
- Index storage.
- Data page management.
- Buffer pool management.
- Transaction processing.
- Concurrency control.
- Row-level locking where applicable.
- Multi-Version Concurrency Control.
- Data retrieval.

### Clustered index

InnoDB stores table records in its clustered index.

When a primary key exists, it is used as the clustered index.

In this project:

```sql
PRIMARY KEY (order_id)
```

The table records are organized according to the clustered primary-key index.

### Secondary index

A secondary index provides another access path to table records.

For example:

```sql
CREATE INDEX idx_order_status
ON query_lab_orders(order_status);
```

InnoDB secondary index entries also contain the primary key value.

If a query requires columns not available in the secondary index, additional clustered-record access may be needed.

---

## 28. Buffer Pool and Caching

The InnoDB buffer pool caches data and index pages in memory.

When a query requests data, the required pages may already be available in memory or may need to be loaded from persistent storage.

This can influence measured execution time.

For example:

- A query executed for the first time may require additional page loading.
- A repeated query may benefit from cached pages.
- Different runs may experience different system conditions.

This is why repeated measurements are useful.

However, repeated measurements alone do not guarantee controlled cache conditions.

In this project, five client-side elapsed-time measurements were collected per query and configuration.

Cache conditions were not explicitly controlled.

The timing results should therefore be interpreted as practical observations.

---

## 29. Multi-Version Concurrency Control (MVCC)

Multi-Version Concurrency Control is a mechanism used by InnoDB to support concurrent transactions.

MVCC allows appropriate consistent reads to access versions of records according to transaction visibility rules.

It helps manage situations in which multiple transactions read or modify data concurrently.

For example:

- Transaction A reads order records.
- Transaction B updates an order.
- Transaction A may continue to observe an appropriate consistent version depending on its transaction isolation level and read behavior.

MVCC is an important part of database execution and transaction processing.

It is not the main variable measured in the index experiments of this project.

---

## 30. Result Delivery

After the required rows are produced, MySQL returns the result set to the client.

The client may:

- Display the rows.
- Fetch all records.
- Process them using Python.
- Export them to a file.
- Store them for further analysis.

The measured client-side elapsed time may include:

- Database execution.
- Communication overhead.
- Connector overhead.
- Fetching result rows.
- Local system variability.

Therefore, client-side timing should not be interpreted as pure database-engine execution time.

---

## 31. Practical Experiment Design

The experiment was designed to keep the query and dataset consistent while changing the index configuration.

### Controlled elements

- Same database table.
- Same synthetic dataset.
- Same filtering column.
- Same requested output column.
- Same query structure.
- Same database environment.
- Same number of repeated timing measurements.

### Experimental variable

The main variable changed between configurations was the available index.

### Experiment configurations

| Configuration | Available secondary index |
|---|---|
| Baseline | None |
| Single index | order_status |
| Composite index | order_status, customer_id |

### Queries tested

The following statuses were tested:

- Returned.
- Cancelled.
- Pending.
- Delivered.

The purpose was to investigate how different predicate matching proportions affect execution behavior and measured performance.

---

## 32. Automated Experiment Workflow

Python was used to automate the execution of SQL experiments.

The workflow includes:

1. Connecting to the MySQL database.
2. Verifying the initial index configuration.
3. Refreshing database statistics.
4. Running EXPLAIN.
5. Running EXPLAIN ANALYZE.
6. Executing repeated timing measurements.
7. Fetching the query results.
8. Saving execution information.
9. Creating the single-column index.
10. Repeating the experiments.
11. Replacing the single-column index with the composite index.
12. Repeating the experiments.
13. Saving the results in separate directories.

### Result directory structure

```text
results/
|
|-- baseline/
|   |-- returned.txt
|   |-- cancelled.txt
|   |-- pending.txt
|   |-- delivered.txt
|
|-- single_index/
|   |-- returned.txt
|   |-- cancelled.txt
|   |-- pending.txt
|   |-- delivered.txt
|
|-- composite_index/
    |-- returned.txt
    |-- cancelled.txt
    |-- pending.txt
    |-- delivered.txt
```

This structure allows each configuration and status to be analyzed separately.

---

## 33. Performance Comparison

The following average client-side elapsed times were observed across five measurements for each configuration.

| Order status | Baseline | Single index | Composite index |
|---|---:|---:|---:|
| Returned | 84.24 ms | 16.98 ms | 11.37 ms |
| Cancelled | 93.59 ms | 72.39 ms | 50.38 ms |
| Pending | 94.46 ms | 71.81 ms | 67.15 ms |
| Delivered | 507.04 ms | 423.45 ms | 378.06 ms |

### Composite index improvement over baseline

| Order status | Selectivity | Time reduction |
|---|---:|---:|
| Returned | 1% | 86.50% |
| Cancelled | 7% | 46.16% |
| Pending | 12% | 28.92% |
| Delivered | 80% | 25.44% |

### Returned-order comparison

```text
Baseline         84.24 ms
Single index     16.98 ms
Composite index  11.37 ms
```

### Returned-order speedup

```text
Speedup = Baseline time / Composite index time

Speedup = 84.2372 / 11.3716
        = approximately 7.41 times
```

### Returned-order time reduction

```text
Time reduction =
((Baseline time - Composite index time) / Baseline time) × 100
```

```text
((84.2372 - 11.3716) / 84.2372) × 100
= approximately 86.50%
```

These are observed client-side timing results for this dataset and environment.

They should not be interpreted as universal performance guarantees.

---

## 34. Comparison of Execution Strategies

For the returned-order query, the following execution information was observed:

| Property | Baseline | Single index | Composite index |
|---|---|---|---|
| SQL query | Same | Same | Same |
| Matching rows | 1,000 | 1,000 | 1,000 |
| Estimated matching rows | 9,539 | 1,000 | 1,000 |
| Estimated cost | 9,643 | 350 | 118 |
| Access strategy | Full scan | Index lookup | Covering index lookup |
| Covering index | No | No | Yes |
| Average elapsed time | 84.24 ms | 16.98 ms | 11.37 ms |

The result requirement remained unchanged.

However, the physical execution strategy and measured performance changed because the available indexes changed.

This demonstrates the importance of understanding execution plans rather than focusing only on SQL syntax.

---

## 35. Index Maintenance Overhead

Indexes can improve retrieval performance, but they also introduce additional costs.

Potential disadvantages include:

- Additional storage usage.
- Additional work during INSERT operations.
- Additional work during UPDATE operations.
- Additional work during DELETE operations.
- Additional index maintenance.
- More alternatives for the optimizer to consider.

For example, if a table contains several indexes, inserting a new record may require updating multiple index structures.

The objective is not to create an index on every column.

The objective is to create indexes that support important query patterns and provide useful benefits for the overall workload.

---

## 36. Limitations of the Experiment

The project has the following limitations:

- The dataset is synthetic rather than production data.
- The experiment uses 100,000 records.
- Only a limited number of query patterns were tested.
- The main performance variable is index configuration.
- Cache conditions were not explicitly controlled.
- Timing measurements include client-side overhead.
- Concurrent production workloads were not simulated.
- Write-operation overhead was not benchmarked.
- Histogram behavior was not experimentally evaluated.
- Results may differ on other hardware, database versions, and datasets.

These limitations are important when interpreting the results.

The project demonstrates practical database behavior without claiming universal performance guarantees.

---

## 37. Key Findings

The main findings of this project are:

1. SQL execution involves multiple conceptual processing stages.

2. Parsing and semantic analysis identify different categories of invalid statements.

3. The same logical query can have different physical execution strategies.

4. The optimizer uses available information to estimate execution costs.

5. Cardinality estimates can differ significantly from actual row counts.

6. Predicate selectivity influences the amount of data satisfying a condition.

7. Appropriate indexes can reduce unnecessary data access.

8. A single-column index can improve filtering performance.

9. A composite index can support both filtering and requested output columns.

10. A covering index can avoid additional clustered-record retrieval for the covered query.

11. Estimated optimizer costs are not equivalent to measured execution time.

12. EXPLAIN and EXPLAIN ANALYZE provide different but complementary execution information.

13. Client-side timing includes more than database-engine execution.

14. Index usefulness depends on the query, data distribution, and workload.

15. Performance conclusions should be based on observed evidence and appropriate experimental limitations.

---

## 38. Complete Conceptual Example

Consider the original query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The conceptual processing sequence is:

### Step 1: Identify tokens

```text
SELECT
customer_id
FROM
query_lab_orders
WHERE
order_status
=
'returned'
```

### Step 2: Check SQL grammar

The database interprets the statement structure.

### Step 3: Validate references

The database checks whether query_lab_orders and the referenced columns are valid.

### Step 4: Represent the required operations

```text
Access relation
Filter returned orders
Produce customer_id values
```

### Step 5: Evaluate execution alternatives

```text
Alternative A: Full table scan
Alternative B: Single-column index lookup
Alternative C: Composite covering index lookup
```

### Step 6: Select a physical plan

The optimizer selects a plan based on the available indexes, statistics, and estimated costs.

### Step 7: Execute the selected plan

The execution engine performs the selected operations.

### Step 8: Retrieve data

The storage engine provides the required data.

### Step 9: Return the result

The matching customer_id values are returned to the client.

---

## 39. Conclusion

A SQL query is more than a command that retrieves data from a database.

Internally, the database must identify the components of the statement, validate its structure and meaning, represent the required operations, evaluate execution alternatives, select a physical plan, retrieve data, and return the result.

The practical experiments in this project demonstrate that the same SQL query can produce the same logical result through different physical execution strategies.

Using a controlled synthetic dataset containing 100,000 orders, the project compared a baseline full table scan, a single-column index, and a composite covering index.

For the returned-order query, the observed average client-side elapsed time decreased from approximately 84.24 milliseconds in the baseline configuration to 11.37 milliseconds with the composite covering index.

The project also demonstrates the importance of cardinality estimation, predicate selectivity, index design, database statistics, and execution-plan analysis.

The central lesson is that SQL performance depends not only on what a query requests, but also on how the database retrieves the requested information.

Understanding the query processing pipeline provides a foundation for analyzing database performance, interpreting execution plans, designing useful indexes, and making evidence-based optimization decisions.