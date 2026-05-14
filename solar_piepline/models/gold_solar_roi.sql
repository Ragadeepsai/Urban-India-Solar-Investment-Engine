-- gold_solar_roi.sql
{{ config(materialized='table') }}
WITH city_annual AS (
    SELECT 
        city,
        SUM(monthly_irradiance_kwh_m2) / COUNT(DISTINCT year) AS avg_annual_irradiance_kwh_m2,
        MAX(grid_import_tariff_inr) AS import_rate,
        MAX(grid_export_tariff_inr) AS export_rate
    FROM {{ ref('silver_solar_joined') }}
    GROUP BY city
),

panels AS (
    SELECT * FROM {{ ref('panel_type') }}
),

base_math AS (
    SELECT 
        c.city,
        p.panel_type,
        p.brand_example,
        c.import_rate AS grid_tariff_inr,
        
        -- UNIT ECONOMICS
        (c.avg_annual_irradiance_kwh_m2 * p.efficiency) AS year_1_gen,
        (c.avg_annual_irradiance_kwh_m2 * p.efficiency * c.import_rate) AS year_1_sav,
        (((c.avg_annual_irradiance_kwh_m2 * p.efficiency) * (1 - POWER(1 - p.degradation_rate, 25)) / p.degradation_rate) * c.import_rate) AS lifetime_sav,

        -- Explicitly define the Regional Labor Multiplier for transparency
        (CASE 
            WHEN c.city IN ('Mumbai', 'Delhi') THEN 1.10
            WHEN c.city IN ('Bengaluru', 'Chennai') THEN 1.05
            ELSE 1.00 
        END) AS installation_multiplier,

        -- Upfront Cost per sq meter using the explicit multiplier
        (CASE 
            WHEN p.panel_type = 'Budget' THEN (150000 / 15)
            WHEN p.panel_type = 'Standard' THEN (180000 / 15)
            WHEN p.panel_type = 'Premium' THEN (220000 / 15)
            ELSE (180000 / 15) 
        END) * (CASE 
            WHEN c.city IN ('Mumbai', 'Delhi') THEN 1.10
            WHEN c.city IN ('Bengaluru', 'Chennai') THEN 1.05
            ELSE 1.00 
        END) AS upfront_cost

        -- REMOVED: The hardcoded EV assumption. 
        -- The frontend will handle this via user input.

    FROM city_annual c
    CROSS JOIN panels p
)

SELECT 
    city,
    panel_type,
    brand_example,
    grid_tariff_inr,
    installation_multiplier,

    -- Formatted Financials
    ROUND(year_1_gen, 2) AS year_1_generation_kwh_per_sqm,
    ROUND(year_1_sav, 0) AS year_1_savings_inr_per_sqm,
    ROUND(lifetime_sav, 0) AS lifetime_25yr_savings_inr_per_sqm,
    ROUND(upfront_cost, 0) AS estimated_upfront_cost_inr_per_sqm,

    -- Net Profit
    ROUND(lifetime_sav - upfront_cost, 0) AS net_profit_inr_per_sqm,

    -- Base Payback Period
    ROUND(upfront_cost / year_1_sav, 2) AS payback_period_years,

    -- Executive KPI: ROI Percentage over 25 Years
    ROUND(((lifetime_sav - upfront_cost) / upfront_cost) * 100, 1) AS roi_percentage_25yr,

    -- Viability Category
    CASE   
        WHEN (upfront_cost / year_1_sav) < 4 THEN 'HIGHLY VIABLE'
        WHEN (upfront_cost / year_1_sav) < 6 THEN 'VIABLE'  
        WHEN (upfront_cost / year_1_sav) < 8 THEN 'MARGINAL'  
        ELSE 'NOT VIABLE'
    END AS viability_category,

    -- Window Function
    RANK() OVER (PARTITION BY panel_type ORDER BY (upfront_cost / year_1_sav) ASC) AS city_rank_by_roi

FROM base_math
ORDER BY panel_type, city_rank_by_roi