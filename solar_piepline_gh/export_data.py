import duckdb
import os


# Connect to your DuckDB database file
db_path = os.path.join(os.path.dirname(__file__), 'dev.duckdb')
con = duckdb.connect(db_path)

# Export the Gold table to a CSV file
con.execute("COPY main.gold_solar_roi TO 'gold_solar_roi_final.csv' (HEADER, DELIMITER ',')")

print("Export Complete! Check your folder for the CSV.")