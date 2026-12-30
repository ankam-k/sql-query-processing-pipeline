import os
import time
from pathlib import Path

import mysql.connector
from dotenv import load_dotenv


ROOT = Path(__file__).resolve().parent.parent

load_dotenv(ROOT / ".env", override=True)

REPEATS = 5

QUERIES = {
    "returned": """
        SELECT customer_id
        FROM query_lab_orders
        WHERE order_status = 'returned'
    """,
    "cancelled": """
        SELECT customer_id
        FROM query_lab_orders
        WHERE order_status = 'cancelled'
    """,
    "pending": """
        SELECT customer_id
        FROM query_lab_orders
        WHERE order_status = 'pending'
    """,
    "delivered": """
        SELECT customer_id
        FROM query_lab_orders
        WHERE order_status = 'delivered'
    """
}


def get_connection():
    return mysql.connector.connect(
        host=os.getenv("MYSQL_HOST", "localhost"),
        port=int(os.getenv("MYSQL_PORT", 3306)),
        user=os.getenv("MYSQL_USER"),
        password=os.getenv("MYSQL_PASSWORD"),
        database=os.getenv("MYSQL_DATABASE")
    )


def execute(cursor, query):
    cursor.execute(query)
    if cursor.with_rows:
        return cursor.fetchall()
    return []


def save_plan(folder, status, explain, analyze, timings, rows):
    folder.mkdir(parents=True, exist_ok=True)

    content = [
        f"Status: {status}",
        f"Rows returned: {rows}",
        f"Client timings (ms): {timings}",
        "",
        "=== EXPLAIN ===",
        str(explain),
        "",
        "=== EXPLAIN ANALYZE ===",
        *[str(row[0]) for row in analyze],
        ""
    ]

    (folder / f"{status}.txt").write_text(
        "\n".join(content), encoding="utf-8"
    )


def run_phase(cursor, name):
    print(f"\n=== {name.upper()} ===")
    folder = ROOT / "results" / name

    for status, query in QUERIES.items():
        explain = execute(cursor, "EXPLAIN " + query)
        analyze = execute(cursor, "EXPLAIN ANALYZE " + query)
        timings = []
        for _ in range(REPEATS):
            start = time.perf_counter()
            result = execute(cursor, query)
            timings.append(round((time.perf_counter() - start) * 1000, 3))
        save_plan(folder, status, explain, analyze, timings, len(result))
        print(f"{status}: {len(result)} rows | {timings} ms")


def main():
    connection = get_connection()
    cursor = connection.cursor()
    try:
        # Require a clean baseline; never drop an existing user index.
        execute(cursor, "SHOW INDEX FROM query_lab_orders")
        existing = {row[2] for row in cursor.fetchall()} if False else set()
        # Use a dictionary cursor separately for index validation.
        check = connection.cursor(dictionary=True)
        try:
            check.execute("SHOW INDEX FROM query_lab_orders")
            indexes = {row["Key_name"] for row in check.fetchall()}
        finally:
            check.close()
        if indexes != {"PRIMARY"}:
            raise RuntimeError(f"Expected primary key only; found {indexes}. Restore a clean baseline before rerunning.")

        for name in ("baseline", "single_index", "composite_index"):
            if name == "single_index":
                execute(cursor, "CREATE INDEX idx_order_status ON query_lab_orders(order_status)")
            elif name == "composite_index":
                execute(cursor, "DROP INDEX idx_order_status ON query_lab_orders")
                execute(cursor, "CREATE INDEX idx_status_customer ON query_lab_orders(order_status, customer_id)")
            execute(cursor, "ANALYZE TABLE query_lab_orders")
            run_phase(cursor, name)
    finally:
        cursor.close()
        connection.close()


if __name__ == "__main__":
    main()