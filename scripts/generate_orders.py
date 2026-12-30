import os
import random
from datetime import datetime, timedelta
from decimal import Decimal

import mysql.connector
from dotenv import load_dotenv


from pathlib import Path

ENV_PATH = Path(__file__).resolve().parent.parent / ".env"
load_dotenv(ENV_PATH, override=True)

TOTAL_ORDERS = 100_000
BATCH_SIZE = 5_000
RANDOM_SEED = 42

random.seed(RANDOM_SEED)

STATUS_COUNTS = {
    "delivered": 80_000,
    "pending": 12_000,
    "cancelled": 7_000,
    "returned": 1_000
}


def get_connection():
    return mysql.connector.connect(
        host=os.getenv("MYSQL_HOST", "localhost"),
        port=int(os.getenv("MYSQL_PORT", 3306)),
        user=os.getenv("MYSQL_USER"),
        password=os.getenv("MYSQL_PASSWORD"),
        database=os.getenv("MYSQL_DATABASE")
    )


def generate_order(order_id, status):
    start_date = datetime(2024, 1, 1)

    order_date = start_date + timedelta(
        days=random.randint(0, 729),
        seconds=random.randint(0, 86399)
    )

    customer_id = random.randint(1, 20_000)

    order_value = Decimal(
        random.randint(1000, 500000)
    ) / Decimal("100")

    return (
        order_id,
        customer_id,
        status,
        order_date,
        order_value
    )


def insert_orders(connection, orders):
    query = """
        INSERT INTO query_lab_orders (
            order_id,
            customer_id,
            order_status,
            order_date,
            order_value
        )
        VALUES (%s, %s, %s, %s, %s)
    """

    cursor = connection.cursor()

    try:
        cursor.executemany(query, orders)
        connection.commit()
    except mysql.connector.Error:
        connection.rollback()
        raise
    finally:
        cursor.close()


def main():
    print("=" * 60)
    print("SQL QUERY PROCESSING PIPELINE - DATA GENERATOR")
    print("=" * 60)

    if sum(STATUS_COUNTS.values()) != TOTAL_ORDERS:
        raise ValueError("Status counts do not match total orders.")

    connection = get_connection()
    cursor = connection.cursor()

    try:
        cursor.execute(
            "SELECT COUNT(*) FROM query_lab_orders"
        )

        existing_rows = cursor.fetchone()[0]

        if existing_rows > 0:
            print(
                f"Table already contains {existing_rows:,} rows."
            )
            print(
                "Skipping insertion to prevent duplicate records."
            )
            print(
                "Recreate the table before generating fresh data."
            )
            return

    finally:
        cursor.close()

    statuses = []

    for status, count in STATUS_COUNTS.items():
        statuses.extend([status] * count)

    random.shuffle(statuses)

    batch = []
    inserted = 0

    try:
        for order_id, status in enumerate(statuses, start=1):
            order = generate_order(order_id, status)
            batch.append(order)

            if len(batch) == BATCH_SIZE:
                insert_orders(connection, batch)
                inserted += len(batch)

                print(
                    f"Inserted {inserted:,}/{TOTAL_ORDERS:,} orders"
                )

                batch.clear()

        if batch:
            insert_orders(connection, batch)
            inserted += len(batch)

            print(
                f"Inserted {inserted:,}/{TOTAL_ORDERS:,} orders"
            )

        print("\nData generation completed successfully.")

    finally:
        connection.close()


if __name__ == "__main__":
    main()