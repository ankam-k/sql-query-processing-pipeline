# SQL Parsing and Semantic Analysis

## 1. Introduction

When a SQL query is submitted to MySQL, the database does not immediately execute it. It first needs to understand the query, check whether it is valid, and identify the database objects involved.

Two important stages in this process are:

- Parsing
- Semantic analysis

Parsing checks the structure and grammatical correctness of a SQL statement.

Semantic analysis checks whether the statement makes sense according to the database schema.

These stages happen before the database chooses an execution strategy.

---

## 2. SQL Query Used in This Project

Consider the following query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

This query retrieves the customer IDs of orders whose status is `returned`.

Although the query is simple for a human to understand, MySQL must process it internally before retrieving the requested records.

The processing involves:

1. Identifying keywords and values.
2. Checking the SQL syntax.
3. Constructing an internal representation.
4. Checking whether the table exists.
5. Checking whether the columns exist.
6. Understanding the filtering condition.
7. Passing the validated query representation to later processing stages.

---

## 3. Lexical Analysis

Lexical analysis is the process of breaking a SQL statement into smaller meaningful units called tokens.

Consider the query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The query contains the following tokens:

| Token | Token type |
|---|---|
| SELECT | SQL keyword |
| customer_id | Column identifier |
| FROM | SQL keyword |
| query_lab_orders | Table identifier |
| WHERE | SQL keyword |
| order_status | Column identifier |
| = | Comparison operator |
| 'returned' | String literal |
| ; | Statement terminator |

Each token has a particular role in the SQL statement.

For example:

- `SELECT` indicates which values should be returned.
- `customer_id` identifies the requested column.
- `FROM` introduces the source table.
- `query_lab_orders` identifies the source table.
- `WHERE` introduces a filtering condition.
- `=` represents an equality comparison.
- `'returned'` represents the value being compared.

Lexical analysis allows the database to distinguish SQL keywords, identifiers, operators, and literal values.

---

## 4. Keywords, Identifiers and Literals

### 4.1 Keywords

Keywords are words that have predefined meanings in SQL.

Examples:

```sql
SELECT
FROM
WHERE
JOIN
GROUP BY
ORDER BY
HAVING
LIMIT
```

These keywords help describe the operation requested by the user.

### 4.2 Identifiers

Identifiers are names assigned to database objects.

Examples from this project:

```sql
query_lab_orders
order_id
customer_id
order_status
order_date
order_value
```

The database uses identifiers to locate tables, columns, indexes, and other database objects.

### 4.3 Literals

Literals are fixed values written directly in a SQL statement.

Examples:

```sql
'returned'
1000
2500.50
'2025-01-01'
```

In the following condition:

```sql
WHERE order_status = 'returned'
```

`order_status` is a column identifier, while `'returned'` is a string literal.

Understanding this distinction is important because the database needs to know whether a value refers to a column or to a fixed comparison value.

---

## 5. Parsing

After identifying the meaningful tokens, the database checks whether they follow the grammatical rules of SQL.

This process is called parsing.

Parsing answers questions such as:

- Is the SQL statement grammatically valid?
- Are the clauses arranged correctly?
- Are required expressions present?
- Are operators used in valid positions?
- Are parentheses properly matched?
- Is the statement structured according to SQL grammar?

Consider the following valid query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The query contains:

- A `SELECT` clause.
- A `FROM` clause.
- A `WHERE` clause.
- A comparison expression.

The parser recognizes these components and their relationships.

---

## 6. SQL Clause Structure

A simple SQL query generally follows this structure:

```sql
SELECT column_name
FROM table_name
WHERE condition;
```

Each clause has a specific purpose.

| Clause | Purpose |
|---|---|
| SELECT | Specifies the expressions to return |
| FROM | Specifies the source table |
| WHERE | Specifies the filtering condition |

For our project:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The structure can be understood as:

```text
SQL Statement
│
├── SELECT clause
│   └── customer_id
│
├── FROM clause
│   └── query_lab_orders
│
└── WHERE clause
    └── Equality comparison
        ├── order_status
        └── 'returned'
```

This is a simplified conceptual representation of the query structure.

It helps explain how a database understands the relationship between different parts of a statement.

---

## 7. Parse Tree

A parse tree is a structured representation of a statement according to grammatical rules.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

A simplified conceptual parse tree is:

```text
                     SELECT Statement
                            |
          +-----------------+-----------------+
          |                 |                 |
      SELECT Clause      FROM Clause       WHERE Clause
          |                 |                 |
     customer_id     query_lab_orders      Comparison
                                             |
                                      +------+------+
                                      |             |
                                 order_status    'returned'
                                      \             /
                                       Equality (=)
```

The tree represents the relationships between the components of the SQL statement.

Instead of treating the query as one continuous string, the database can work with a structured representation of its meaning.

The diagram above is educational and does not claim to reproduce MySQL's exact internal parse tree implementation.

---

## 8. Syntax Errors

A syntax error occurs when a SQL statement violates the grammatical rules of the SQL language.

### Example 1: Missing SELECT keyword

Incorrect query:

```sql
customer_id
FROM query_lab_orders;
```

Correct query:

```sql
SELECT customer_id
FROM query_lab_orders;
```

The first query does not begin with a valid SQL statement keyword.

### Example 2: Incorrect clause order

Incorrect query:

```sql
SELECT customer_id
WHERE order_status = 'returned'
FROM query_lab_orders;
```

Correct query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The `WHERE` clause must appear in the appropriate position according to SQL grammar.

### Example 3: Missing comparison value

Incorrect query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = ;
```

Correct query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The equality operator requires a valid expression on both sides.

### Example 4: Unmatched parentheses

Incorrect query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE (order_status = 'returned';
```

Correct query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE (order_status = 'returned');
```

The opening parenthesis must have a matching closing parenthesis.

When a syntax error is detected, MySQL returns an error instead of executing the requested query.

---

## 9. Semantic Analysis

A query can be grammatically correct but still be invalid according to the database schema.

Semantic analysis checks whether the SQL statement refers to meaningful and valid database objects.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

MySQL needs to verify that:

- The referenced table exists.
- The `customer_id` column exists.
- The `order_status` column exists.
- The columns can be resolved to the correct table.
- The expressions can be evaluated according to their data types.
- The current user has the required permissions.

These checks are conceptually associated with semantic validation and name resolution.

---

## 10. Database Schema Used for Validation

The table used in this project was created using the following structure:

```sql
CREATE TABLE query_lab_orders (
    order_id BIGINT PRIMARY KEY,
    customer_id BIGINT NOT NULL,
    order_status VARCHAR(30) NOT NULL,
    order_date DATETIME NOT NULL,
    order_value DECIMAL(12, 2) NOT NULL
);
```

The table contains five columns.

| Column | Data type | Purpose |
|---|---|---|
| order_id | BIGINT | Unique order identifier |
| customer_id | BIGINT | Customer identifier |
| order_status | VARCHAR(30) | Current order status |
| order_date | DATETIME | Date and time of the order |
| order_value | DECIMAL(12,2) | Monetary value of the order |

During query validation, MySQL uses metadata describing the table and its columns.

This metadata allows the database to understand the available columns and their data types.

---

## 11. Checking Whether a Table Exists

Consider the query:

```sql
SELECT customer_id
FROM unknown_orders;
```

The SQL statement is grammatically correct.

However, if the table `unknown_orders` does not exist in the relevant database, MySQL cannot resolve the table reference.

A typical error is:

```text
ERROR 1146 (42S02): Table does not exist
```

The correct query in this project is:

```sql
SELECT customer_id
FROM query_lab_orders;
```

This illustrates an important distinction:

- Syntax validation checks whether the statement follows SQL grammar.
- Semantic validation checks whether the referenced database objects are valid.

A statement can pass syntax validation and still fail semantic validation.

---

## 12. Checking Whether a Column Exists

Consider:

```sql
SELECT customer_name
FROM query_lab_orders;
```

The statement follows valid SQL grammar.

However, the project table does not contain a column named `customer_name`.

The available columns are:

```text
order_id
customer_id
order_status
order_date
order_value
```

A typical MySQL error is:

```text
ERROR 1054 (42S22): Unknown column
```

The correct query is:

```sql
SELECT customer_id
FROM query_lab_orders;
```

The database must resolve every referenced column before the query can proceed successfully.

---

## 13. Name Resolution

Name resolution is the process of associating names written in a SQL query with the appropriate database objects.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders;
```

The database must determine that:

- `query_lab_orders` refers to the project table.
- `customer_id` refers to a column belonging to that table.

Name resolution becomes more important when queries contain multiple tables.

For example, consider a hypothetical join:

```sql
SELECT customer_id
FROM orders
JOIN customers
ON orders.customer_id = customers.customer_id;
```

If both tables contain a column named `customer_id`, the database may not know which column is intended in the `SELECT` clause.

A clearer version is:

```sql
SELECT orders.customer_id
FROM orders
JOIN customers
ON orders.customer_id = customers.customer_id;
```

The table name qualifies the column reference.

Another commonly used approach is to assign table aliases.

```sql
SELECT o.customer_id
FROM orders AS o
JOIN customers AS c
ON o.customer_id = c.customer_id;
```

Here:

- `o` is an alias for `orders`.
- `c` is an alias for `customers`.
- `o.customer_id` identifies the customer ID column from `orders`.
- `c.customer_id` identifies the customer ID column from `customers`.

These join examples are hypothetical illustrations of name resolution, not part of the project's measured experiments.

---

## 14. Ambiguous Column References

An ambiguous column reference occurs when the database cannot determine which column is intended.

Suppose two tables both contain a column named `customer_id`.

The following query may produce an ambiguity error:

```sql
SELECT customer_id
FROM orders
JOIN customers
ON orders.customer_id = customers.customer_id;
```

The problem is that `customer_id` in the `SELECT` clause could refer to either table.

A typical MySQL error is:

```text
ERROR 1052 (23000): Column is ambiguous
```

The problem can be resolved by qualifying the column:

```sql
SELECT orders.customer_id
FROM orders
JOIN customers
ON orders.customer_id = customers.customer_id;
```

This is an example of a semantic problem rather than a grammatical problem.

The SQL structure is valid, but the intended column cannot be identified uniquely.

---

## 15. Data Type Validation

Columns in a database have defined data types.

In this project:

```sql
order_id BIGINT
customer_id BIGINT
order_status VARCHAR(30)
order_date DATETIME
order_value DECIMAL(12, 2)
```

These data types describe the kinds of values stored in each column.

For example:

- `BIGINT` stores integer values.
- `VARCHAR` stores variable-length character strings.
- `DATETIME` stores date and time values.
- `DECIMAL` stores exact numeric values with defined precision and scale.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The `order_status` column is defined as:

```sql
VARCHAR(30)
```

The literal `'returned'` is a string value.

This is a natural string equality comparison.

Similarly:

```sql
SELECT order_id
FROM query_lab_orders
WHERE order_value > 1000;
```

The `order_value` column is numeric, and `1000` is a numeric literal.

This is a numeric comparison.

MySQL can also perform implicit type conversions in some situations. Therefore, a comparison involving different data types does not necessarily produce an error.

For example:

```sql
SELECT order_id
FROM query_lab_orders
WHERE customer_id = '100';
```

Although `'100'` is written as a string literal, MySQL may convert it for comparison with the numeric column.

For clarity and predictable behavior, it is generally better to use compatible data types explicitly.

---

## 16. Implicit Type Conversion

Implicit type conversion occurs when the database automatically converts a value from one data type to another.

Consider:

```sql
SELECT order_id
FROM query_lab_orders
WHERE customer_id = '100';
```

Here:

- `customer_id` is a `BIGINT` column.
- `'100'` is a string literal.

MySQL may convert the string value into a numeric form during evaluation.

A clearer version is:

```sql
SELECT order_id
FROM query_lab_orders
WHERE customer_id = 100;
```

The second version expresses the intended numeric comparison directly.

Implicit conversion can affect comparison behavior and, in some cases, index usage or performance.

However, its actual effect depends on the data types, expressions, and query execution plan.

This project does not include a controlled benchmark of implicit type conversion, so no performance difference is claimed here.

---

## 17. Permission Validation

Before accessing database objects, MySQL must ensure that the current user has the necessary privileges.

For example:

```sql
SELECT customer_id
FROM query_lab_orders;
```

The current database user must have permission to read the relevant table or columns.

MySQL permissions can be granted using statements such as:

```sql
GRANT SELECT
ON sql_query_lab.query_lab_orders
TO 'example_user'@'localhost';
```

This example grants read permission to a hypothetical database user.

If the user does not have the necessary privileges, MySQL returns an access-related error.

Permission validation is important because database objects may contain private or restricted information.

The ability to write a valid SQL query does not automatically provide permission to execute it.

---

## 18. Difference Between Syntax and Semantic Errors

Syntax errors and semantic errors occur for different reasons.

### Syntax error

A syntax error means that the statement violates SQL grammar.

Example:

```sql
SELECT
FROM query_lab_orders;
```

The `SELECT` clause is missing a valid expression.

### Semantic error

A semantic error means that the statement follows valid grammar but contains an invalid reference or meaning.

Example:

```sql
SELECT unknown_column
FROM query_lab_orders;
```

The query structure is valid, but `unknown_column` does not exist in the project table.

### Comparison

| Feature | Syntax error | Semantic error |
|---|---|---|
| Meaning | Invalid SQL grammar | Invalid reference or meaning |
| Table existence required | Not necessarily | Yes, when resolving table references |
| Column existence required | Not necessarily | Yes, when resolving column references |
| Example | Missing expression | Unknown column |
| Can execution proceed? | No | No |

A useful way to remember the difference is:

- Syntax asks whether the statement is written correctly.
- Semantics asks whether the statement makes sense in the database.

---

## 19. SQL Rewriting After Validation

After the database understands and validates the query, it can perform transformations that preserve the intended result while simplifying further processing.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The database can identify two important operations:

1. Filter rows where `order_status` is `returned`.
2. Return only the `customer_id` column.

Conceptually:

```text
Project customer_id
        |
Filter order_status = 'returned'
        |
query_lab_orders
```

This representation focuses on the operations required by the query.

For more complex queries, rewriting may involve:

- Simplifying constant expressions.
- Moving eligible filtering conditions.
- Transforming certain subqueries.
- Simplifying redundant expressions.
- Reorganizing query operations while preserving semantics.

The exact transformations depend on the database engine and the query.

Rewriting is different from choosing a physical access method.

For example, identifying the filter is part of understanding and representing the query, while choosing an index or table scan is part of execution planning.

---

## 20. Parsing and Semantic Analysis in the Project Query

Consider the actual experiment query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

### Stage 1: Lexical analysis

The database identifies the meaningful tokens:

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

### Stage 2: Parsing

The database checks whether the tokens form a valid SQL statement.

It identifies:

- A selection list.
- A source table reference.
- A filtering expression.

### Stage 3: Semantic validation

The database checks:

| Validation | Expected result in this project |
|---|---|
| Does the table exist? | Yes |
| Does customer_id exist? | Yes |
| Does order_status exist? | Yes |
| Can the columns be resolved? | Yes |
| Is the comparison meaningful? | Yes |

### Stage 4: Query representation

The query can be understood as:

```text
Requested column:
    customer_id

Source:
    query_lab_orders

Condition:
    order_status = 'returned'
```

### Stage 5: Further processing

Once the statement has been understood and validated, MySQL can proceed with optimization and execution planning.

At that point, the database can consider whether to use:

- A full table scan.
- A secondary index.
- A covering composite index.

These alternatives were investigated in the project's indexing experiment.

---

## 21. Relationship With Query Optimization

Parsing and semantic analysis help the database understand what the user wants.

Query optimization determines how the database should retrieve the requested data.

Consider:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

The meaning of the query remains the same across all three project experiments.

The requested result is always the customer IDs associated with returned orders.

However, the physical execution strategy changes depending on the available indexes.

### Experiment 1: Baseline

No secondary index was available on `order_status`.

MySQL performed a full table scan.

### Experiment 2: Single-column index

An index was created on:

```sql
order_status
```

MySQL used the status index to locate matching records.

### Experiment 3: Composite index

A composite index was created on:

```sql
order_status, customer_id
```

MySQL used a covering index access path for the tested query.

The important observation is that the SQL statement remained unchanged.

The difference was in how MySQL physically accessed the data.

Parsing and semantic analysis establish the meaning of the query, while optimization selects a suitable execution strategy.

---

## 22. Observed Execution Plans

The following plans were observed during the project's manual experiment for returned orders.

### 22.1 Baseline execution plan

```text
-> Filter: (query_lab_orders.order_status = 'returned')
   (cost=9643 rows=9539)
   (actual time=0.375..107 rows=1000 loops=1)

    -> Table scan on query_lab_orders
       (cost=9643 rows=95392)
       (actual time=0.367..83.9 rows=100000 loops=1)
```

MySQL performed a table scan and then applied the filtering condition.

The table scan processed 100,000 rows, while the filter returned 1,000 rows.

### 22.2 Single-column index execution plan

```text
-> Index lookup on query_lab_orders
   using idx_order_status
   (order_status='returned')
   (cost=350 rows=1000)
   (actual time=0.497..4.5 rows=1000 loops=1)
```

MySQL used the index on `order_status` to locate matching records.

### 22.3 Composite covering index execution plan

```text
-> Covering index lookup on query_lab_orders
   using idx_status_customer
   (order_status='returned')
   (cost=118 rows=1000)
   (actual time=0.0521..0.455 rows=1000 loops=1)
```

MySQL used the composite index to locate matching entries and obtain the requested customer IDs from the index.

These plans illustrate how a validated query can be executed using different physical access paths.

The actual times shown are from the observed manual plans. They should not be treated as universal performance values.

---

## 23. Why Parsing Is Important

Parsing is important because a database must understand a statement before it can execute it.

Without correct parsing:

- Invalid SQL structures could not be identified reliably.
- The database could not determine the intended operations.
- Query components could not be organized meaningfully.
- Later optimization stages would not have a valid statement to process.

Parsing allows the database to move from raw SQL text toward a structured representation of the requested operation.

---

## 24. Why Semantic Analysis Is Important

Semantic analysis ensures that a syntactically valid query can be interpreted using the available database schema.

It helps detect problems such as:

- Nonexistent tables.
- Nonexistent columns.
- Ambiguous column references.
- Invalid object references.
- Expressions that cannot be evaluated.
- Missing access privileges.

For example:

```sql
SELECT order_status
FROM query_lab_orders;
```

This query is meaningful because `order_status` exists in the table.

However:

```sql
SELECT payment_status
FROM query_lab_orders;
```

cannot be resolved because the project table does not contain a `payment_status` column.

Semantic validation prevents such invalid references from proceeding as successful queries.

---

## 25. Practical Queries to Understand the Table

The following queries can be executed in MySQL to inspect the table used in this project.

### 25.1 Select the project database

```sql
USE sql_query_lab;
```

### 25.2 View the table structure

```sql
DESCRIBE query_lab_orders;
```

This displays information such as:

- Column names.
- Data types.
- Whether null values are allowed.
- Key information.
- Default values.
- Additional column properties.

### 25.3 View the table creation statement

```sql
SHOW CREATE TABLE query_lab_orders;
```

This displays the SQL definition of the table.

It is useful for understanding the exact schema and currently defined indexes.

### 25.4 View available indexes

```sql
SHOW INDEX FROM query_lab_orders;
```

This displays information about indexes associated with the table.

The available indexes can change as different experiment stages are executed.

### 25.5 View sample records

```sql
SELECT *
FROM query_lab_orders
LIMIT 10;
```

This retrieves ten records from the table.

Without an `ORDER BY` clause, SQL does not guarantee a particular result ordering.

These commands are useful for connecting the theoretical concept of semantic validation with the actual database structure.

---

## 26. Important Interview Questions

### Question 1: What is SQL parsing?

SQL parsing is the process of analyzing a SQL statement according to grammatical rules and constructing a structured representation of its components.

### Question 2: What is lexical analysis?

Lexical analysis is the process of identifying meaningful units such as keywords, identifiers, operators, and literals in a SQL statement.

### Question 3: What is semantic analysis?

Semantic analysis checks whether a SQL statement contains valid and meaningful references according to the database schema.

### Question 4: What is the difference between parsing and semantic analysis?

Parsing checks the grammatical structure of the statement, while semantic analysis checks whether its references and expressions make sense in the database.

### Question 5: What is name resolution?

Name resolution is the process of associating names in a SQL statement with the appropriate tables, columns, or other database objects.

### Question 6: What is an ambiguous column?

An ambiguous column is a column reference that cannot be uniquely associated with a particular table or source.

### Question 7: Can a syntactically correct query still fail?

Yes. A query may follow valid SQL grammar but fail because a table or column does not exist, a reference is ambiguous, or the user lacks permission.

### Question 8: Does parsing decide whether an index will be used?

No. Parsing helps determine the structure of the SQL statement. Index selection is considered during optimization and execution planning.

### Question 9: What is implicit type conversion?

Implicit type conversion is the automatic conversion of a value from one data type to another when evaluating an expression.

### Question 10: What happens after a query is validated?

The database can continue with transformations, optimization, execution planning, and ultimately execution of the requested operations.

---

## 27. Key Differences Between Processing Stages

| Stage | Main responsibility | Project example |
|---|---|---|
| Lexical analysis | Identify tokens | Identify SELECT, FROM, WHERE |
| Parsing | Validate grammar | Recognize the query structure |
| Semantic analysis | Validate references | Check customer_id and order_status |
| Query rewriting | Transform query representation | Identify filter and projection |
| Optimization | Choose a suitable strategy | Compare table scan and indexes |
| Physical planning | Define physical operations | Table scan or index lookup |
| Execution | Perform the operations | Retrieve 1,000 matching entries |
| Result delivery | Return requested values | Return customer IDs |

This table summarizes how each stage contributes to processing the project query.

---

## 28. Complete Conceptual Flow

The complete flow for the project query can be summarized as follows:

```text
User submits SQL query
          |
          v
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned'
          |
          v
Lexical Analysis
Identify keywords, identifiers,
operators and literals
          |
          v
Parsing
Check SQL grammar and structure
          |
          v
Semantic Analysis
Resolve table and column references
and validate expressions
          |
          v
Query Representation
Filter returned orders and
project customer_id
          |
          v
Query Optimization
Consider available execution strategies
          |
          v
Physical Execution Plan
Choose table scan or index access
          |
          v
Execution
Retrieve matching records or index entries
          |
          v
Result Delivery
Return customer IDs
```

This diagram is a simplified educational model of query processing. Actual database implementations may combine, reorganize, or interleave internal operations.

---

## 29. Learning Outcome

After understanding parsing and semantic analysis, the following concepts should be clear:

- A SQL query is initially submitted as text.
- The database identifies meaningful components in that text.
- Parsing checks whether the components follow SQL grammar.
- Semantic analysis checks whether the query makes sense according to the schema.
- A syntactically correct query can still contain invalid references.
- Column qualification helps resolve ambiguity.
- Data types influence how expressions are evaluated.
- Permissions control whether database objects can be accessed.
- A validated query can proceed toward optimization and execution.

These concepts explain why writing valid SQL and executing SQL efficiently are related but different tasks.

---

## 30. Conclusion

SQL parsing and semantic analysis are essential parts of understanding a database query.

Parsing converts the submitted SQL statement into a structured representation by identifying its grammatical components.

Semantic analysis ensures that the statement refers to valid database objects and meaningful expressions.

In this project, the query:

```sql
SELECT customer_id
FROM query_lab_orders
WHERE order_status = 'returned';
```

remained logically unchanged across the baseline, single-index, and composite-index experiments.

MySQL first needed to understand the requested operation and validate the referenced table and columns. It could then consider different physical access strategies depending on the available indexes.

This distinction is important:

- Parsing explains how the database understands the query structure.
- Semantic analysis explains how the database validates its meaning.
- Optimization explains how the database chooses an execution strategy.
- Execution explains how the requested data is actually retrieved.

Understanding these stages provides a foundation for studying logical plans, physical plans, cardinality estimation, index selection, and query performance in the remaining project documentation.