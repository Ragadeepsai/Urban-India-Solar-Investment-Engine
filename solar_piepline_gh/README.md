# 🌞 Urban India Solar Investment Decision Engine

> **End-to-end data pipeline + business intelligence tool for solar investment decisions across 6 major Indian cities**

![Python](https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white)
![dbt](https://img.shields.io/badge/dbt-FF694B?logo=dbt&logoColor=white)
![DuckDB](https://img.shields.io/badge/DuckDB-FFF000?logo=duckdb&logoColor=black)
![Power BI](https://img.shields.io/badge/Power_BI-F2C811?logo=powerbi&logoColor=black)
![SQL](https://img.shields.io/badge/SQL-Advanced-blue)

---

## 📌 Business Problem

India's PM Surya Ghar scheme offers up to ₹78,000 in solar subsidies - but most households have no way to evaluate whether solar is actually worth it for *their* city, roof size, and electricity usage. This project answers that question with 20 years of real NASA irradiance data and a financial model that calculates payback period, lifetime savings, and 25-year ROI for every city × panel type combination.

**Key insight discovered:** Electricity tariff rate - not solar irradiance - is the dominant ROI driver.
> Mumbai Premium delivers **735% ROI** vs Bengaluru's **267%** despite receiving *less* sunlight.

---

## 🏗️ Architecture — Medallion Pipeline

```
NASA POWER API (20 years)          Reference Data (CSV seeds)
        │                          city_tariff | panel_type | month_days
        │                                  │
        ▼                                  │
┌─────────────────┐                        │
│   BRONZE LAYER  │  ←── Raw CSV ingestion + Python data quality gatekeeper
│  (seed tables)  │       Validates schema, nulls, and range constraints
└────────┬────────┘       before any data enters DuckDB
         │
         ▼
┌─────────────────┐
│   SILVER LAYER  │  ←── silver_solar_joined.sql
│  (cleaned data) │       Joins NASA irradiance + city tariffs + month days
└────────┬────────┘       Calculates monthly_irradiance_kwh_m2 per city/year
         │
         ▼
┌─────────────────┐
│   GOLD LAYER    │  ←── gold_solar_roi.sql
│ (business-ready)│       CROSS JOIN city × panel type (18 combinations)
└────────┬────────┘       Computes: payback period, 25yr ROI, viability category
         │                RANK() window function ranks cities by ROI per panel type
         ▼
  Power BI Dashboard
  Dynamic DAX + EV scenario toggle + subsidy integration
```

---

## 🔧 Technical Highlights

### Silver Layer - `silver_solar_joined.sql`
- Uses **3 CTEs** to isolate NASA data, city tariff rates, and monthly day counts
- **LEFT JOINs** three seed tables on city and month_num keys
- Computes `monthly_irradiance_kwh_m2 = daily_irradiance × days_in_month` across 20 years
- All table references use dbt's `{{ ref() }}` for dependency tracking

### Gold Layer - `gold_solar_roi.sql`
- `{{ config(materialized='table') }}` - persists results as a physical table in DuckDB
- **`CROSS JOIN`** generates all 18 city × panel type combinations in a single pass
- **Regional installation multipliers** built into CASE WHEN logic (Mumbai/Delhi: 1.10x, Bengaluru/Chennai: 1.05x)
- **25-year financial model** using geometric degradation: `irradiance × efficiency × (1 - (1-degradation)^25) / degradation`
- **`RANK() OVER (PARTITION BY panel_type ORDER BY payback_period ASC)`** - ranks cities within each panel category by ROI
- Viability classification: HIGHLY VIABLE / VIABLE / MARGINAL / NOT VIABLE based on payback period thresholds

### Data Quality Gatekeeper - `dq_gatekeeper.py`
- Validates raw CSV ingestion before any data enters DuckDB
- Built in **pure Python** with no external dependencies to resolve OS-level AppLocker constraints
- Checks: schema integrity, null values, numeric range validation, city name consistency

### dbt Schema Tests - `schema.yml`
- `not_null` tests on critical columns: `city`, `payback_period_years`, `roi_percentage_25yr` in Gold layer
- `not_null` tests on `city`, `monthly_irradiance_kwh_m2` in Silver layer
- Tests run automatically on every `dbt test` execution

---

## 📊 Power BI Dashboard Features

- **Dynamic DAX measures** for year-1 savings, lifetime savings, and net profit
- **PM Surya Ghar subsidy integration** - applies up to ₹78,000 cap automatically
- **0.5% annual panel degradation** modelled across 25 years
- **User-driven EV scenario toggle** - shows ROI impact of EV charging offset
- City × panel type slicer for custom comparison views

---

## 📁 Project Structure

```
Solar_Analytics_Pipeline/
│
├── dq_gatekeeper.py          # Python data quality validator
├── city_tariff.csv           # City electricity tariff rates (seed)
├── month_days.csv            # Days per month reference (seed)
├── panel_type.csv            # Panel specifications: Budget/Standard/Premium
├── solar_long_nasa.csv       # 20-year NASA POWER API irradiance data
│
└── solar_pipeline/           # dbt project
    ├── dbt_project.yml       # dbt configuration
    ├── models/
    │   ├── silver_solar_joined.sql   # Silver layer: cleaned + joined data
    │   ├── gold_solar_roi.sql        # Gold layer: financial ROI model
    │   └── schema.yml               # dbt data quality tests
    ├── seeds/                # Reference CSV loaders
    ├── macros/               # Reusable dbt Jinja macros
    └── tests/                # Custom dbt tests
```

---

## 🚀 How to Run

```bash
# 1. Install dependencies
pip install dbt-duckdb

# 2. Run data quality check
python dq_gatekeeper.py

# 3. Load seeds and run models
dbt seed
dbt run

# 4. Run data tests
dbt test
```

---

## 💡 Key Business Insights

| City | Panel Type | 25yr ROI | Payback Period | Viability |
|------|-----------|----------|----------------|-----------|
| Mumbai | Premium | 735% | ~3.1 years | HIGHLY VIABLE |
| Delhi | Premium | ~580% | ~3.8 years | HIGHLY VIABLE |
| Bengaluru | Premium | 267% | ~5.2 years | VIABLE |

*Full breakdown across all 18 city × panel combinations available in the dashboard.*

---

## 🛠️ Tech Stack

| Component | Technology |
|-----------|-----------|
| Data Ingestion | Python, NASA POWER API |
| Data Quality | Pure Python (dq_gatekeeper) |
| Database | DuckDB (in-process OLAP) |
| Transformations | dbt Core (SQL + Jinja) |
| Visualisation | Power BI (DAX, Star Schema) |
| Architecture | Medallion (Bronze / Silver / Gold) |

---

*Built as a portfolio project demonstrating end-to-end data pipeline design, financial modelling in SQL, and business intelligence delivery.*
