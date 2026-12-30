import os
from pathlib import Path

import mysql.connector
from dotenv import load_dotenv

ENV_PATH = Path(__file__).resolve().parent.parent / ".env"

loaded = load_dotenv(ENV_PATH, override=True)

print("Environment file loaded:", loaded)
print("Host:", os.getenv("MYSQL_HOST"))
print("Port:", os.getenv("MYSQL_PORT"))
print("User:", os.getenv("MYSQL_USER"))
print("Database:", os.getenv("MYSQL_DATABASE"))
print("Password configured:", bool(os.getenv("MYSQL_PASSWORD")))

try:
    connection = mysql.connector.connect(
        host=os.getenv("MYSQL_HOST", "localhost"),
        port=int(os.getenv("MYSQL_PORT", "3306")),
        user=os.getenv("MYSQL_USER"),
        password=os.getenv("MYSQL_PASSWORD"),
        database=os.getenv("MYSQL_DATABASE")
    )

    print("\nMySQL connection successful!")
    print("Server version:", connection.get_server_info())

    cursor = connection.cursor()
    cursor.execute("SELECT DATABASE(), CURRENT_USER()")

    print("Connection details:", cursor.fetchone())

    cursor.close()
    connection.close()

except mysql.connector.Error as error:
    print("\nConnection failed.")
    print("Error code:", error.errno)
    print("SQL state:", error.sqlstate)
    print("Error:", error)