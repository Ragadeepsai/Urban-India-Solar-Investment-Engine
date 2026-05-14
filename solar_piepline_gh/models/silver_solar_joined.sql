-- silver_solar_joined.sql

WITH solar AS (
    SELECT * FROM {{ ref('solar_long_nasa') }}
),

tariff AS (
    SELECT * FROM {{ ref('city_tariff') }}
),

days AS (
    SELECT * FROM {{ ref('month_days') }}
)

SELECT 
    s.city,
    s.year,
    s.month_name AS month,
    s.irradiance AS daily_irradiance_kwh_m2,
    d.days AS days_in_month,
    -- Calculate the total sunlight available for the whole month
    (s.irradiance * d.days) AS monthly_irradiance_kwh_m2,
    t.import_rate AS grid_import_tariff_inr,
    t.export_rate AS grid_export_tariff_inr
FROM solar s
LEFT JOIN days d 
    ON s.month_num = d.month_num 
LEFT JOIN tariff t 
    ON s.city = t.city