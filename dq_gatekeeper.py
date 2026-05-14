import csv
import os
import logging

# 1. Set up a log file so we have an audit trail
logging.basicConfig(filename='data_quality_audit.log', level=logging.INFO, 
                    format='%(asctime)s - %(levelname)s - %(message)s')

def validate_solar_data(file_path):
    print(f"Starting Data Quality Audit on: {file_path}")
    logging.info(f"Starting DQ checks for {file_path}")
    
    if not os.path.exists(file_path):
        logging.error("CRITICAL: File not found. Pipeline halted.")
        print("❌ File not found. Please ensure 'solar_long_nasa.csv' is in the folder.")
        return False

    null_count = 0
    negative_irradiance = 0
    invalid_cities = set()
    valid_cities = {'Bengaluru', 'Delhi', 'Mumbai', 'Hyderabad', 'Chennai', 'Kolkata'}

    try:
        # Open the file using native Python, bypassing Pandas completely
        with open(file_path, mode='r', encoding='utf-8-sig') as file:
            reader = csv.DictReader(file)
            
            for row in reader:
                # Check 1: Nulls (Are any columns empty?)
                if any(value.strip() == '' for value in row.values()):
                    null_count += 1
                
                # Check 2: Negative Irradiance
                try:
                    irradiance = float(row.get('irradiance', 0))
                    if irradiance < 0:
                        negative_irradiance += 1
                except ValueError:
                    pass 
                
                # Check 3: Valid Cities
                city = row.get('city', '').strip()
                if city not in valid_cities:
                    invalid_cities.add(city)

    except Exception as e:
        print(f"Error reading file: {e}")
        return False

    # --- Print Results ---
    passed = True
    if null_count > 0:
        print(f"Check 1 Failed: {null_count} rows with null values found.")
        passed = False
    else:
        print("Check 1 Passed: No null values.")
        
    if negative_irradiance > 0:
        print(f"Check 2 Failed: {negative_irradiance} rows with negative irradiance.")
        passed = False
    else:
        print("Check 2 Passed: Irradiance values are physically possible.")
        
    if invalid_cities:
        print(f"Check 3 Warning: Unexpected cities found: {invalid_cities}")
    else:
        print("Check 3 Passed: City names match schema.")

    if passed:
        print("\nAUDIT COMPLETE: Data is clean and ready for the SQL database.")
        logging.info("SUCCESS: All checks passed.")
        return True
    else:
        logging.error("FAIL: Data quality checks failed.")
        return False

# Run the function
if __name__ == "__main__":
    validate_solar_data('solar_long_nasa.csv')