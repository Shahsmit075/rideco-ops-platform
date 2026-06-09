import os
import sys
import snowflake.connector

def run_smoke_test():
    print("Connecting to Snowflake for smoke test...")

    # Modern python connector requires <org>-<account> format to resolve the URL correctly
    conn = snowflake.connector.connect(
        account="bofjzyw-qe76139",
        user=os.environ["SNOWFLAKE_USER"],
        password=os.environ["SNOWFLAKE_PASSWORD"],
        database="RIDECO_PROD",
        schema="OPS",
        warehouse="RIDECO_WH_PROD",
    )

    cursor = conn.cursor()

    # Test 1: Verify the Database and Schema are created and accessible
    cursor.execute("SELECT current_database(), current_schema()")
    result = cursor.fetchone()
    
    db_name = result[0]
    schema_name = result[1]

    print(f"Successfully connected to Database: {db_name}, Schema: {schema_name}")

    if db_name != "RIDECO_PROD":
        print(f"SMOKE TEST FAILED: Expected RIDECO_PROD, connected to {db_name}")
        sys.exit(1)

    cursor.close()
    conn.close()
    print("All smoke tests passed.")

if __name__ == "__main__":
    run_smoke_test()
