WITH
-- 1.  Gross income inflow (Adjusted Gross Income) for Phoenix-Mesa-Scottsdale, AZ CBSA
irs_filtered AS (
    SELECT
        "DATE",
        "VALUE"
    FROM US_REAL_ESTATE.CYBERSYN.IRS_MIGRATION_BY_CHARACTERISTIC_TIMESERIES
    WHERE "GEO_ID" = 'geoId/C38060'                       -- Phoenix-Mesa-Scottsdale, AZ Metro Area
      AND "VARIABLE_NAME" ILIKE
          'Inflow Returns%adjusted gross income%Year 2%all ages%All AGI classes'
      AND "DATE" IN ('2022-12-31','2023-12-31')           -- start-of-year vs end-of-year 2023
),
irs_change AS (
    SELECT
        'gross_income_inflow'                    AS METRIC,
        ( MAX(CASE WHEN "DATE" = '2023-12-31' THEN "VALUE" END)
        - MAX(CASE WHEN "DATE" = '2022-12-31' THEN "VALUE" END) )
        / NULLIF( MAX(CASE WHEN "DATE" = '2022-12-31' THEN "VALUE" END), 0) * 100
        AS PERCENT_CHANGE
    FROM irs_filtered
),

-- 2.  Seasonally-adjusted purchase-only HPI for the same CBSA
hpi_filtered AS (
    SELECT
        "DATE",
        "VALUE"
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_TIMESERIES
    WHERE "GEO_ID" = 'geoId/C38060'                       -- Phoenix-Mesa-Scottsdale, AZ Metro Area
      AND "VARIABLE"  = 'FHFA_HPI_traditional_purchase-only_monthly_SA'
      AND "DATE" IN ('2023-01-31','2023-12-31')            -- first & last month of 2023
),
hpi_change AS (
    SELECT
        'house_price_index'                   AS METRIC,
        ( MAX(CASE WHEN "DATE" = '2023-12-31' THEN "VALUE" END)
        - MAX(CASE WHEN "DATE" = '2023-01-31' THEN "VALUE" END) )
        / NULLIF( MAX(CASE WHEN "DATE" = '2023-01-31' THEN "VALUE" END), 0) * 100
        AS PERCENT_CHANGE
    FROM hpi_filtered
)

-- Final output: two metrics with their 2023 percentage change
SELECT * FROM irs_change
UNION ALL
SELECT * FROM hpi_change;