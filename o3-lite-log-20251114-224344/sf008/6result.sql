WITH phoenix_counties AS (
    /* Counties that make up the Phoenix-Mesa-Scottsdale, AZ CBSA 38060 */
    SELECT column1 AS "GEO_ID"
    FROM VALUES
        ('geoId/04013'),   -- Maricopa County, AZ
        ('geoId/04021')    -- Pinal County, AZ
),

/* 1.  Aggregate gross-income inflow (Adjusted Gross Income) for the two counties */
agi_by_year AS (
    SELECT 
        "DATE",
        SUM("VALUE") AS "AGI_INFLOW"
    FROM US_REAL_ESTATE.CYBERSYN.IRS_ORIGIN_DESTINATION_MIGRATION_TIMESERIES  AS iom
    JOIN phoenix_counties pc
          ON iom."TO_GEO_ID" = pc."GEO_ID"
    WHERE iom."VARIABLE_NAME" = 'Adjusted Gross Income'
          AND iom."DATE" IN ('2022-12-31', '2023-12-31')
    GROUP BY "DATE"
),

agi_pct_change AS (
    SELECT
        ( MAX(CASE WHEN "DATE" = '2023-12-31' THEN "AGI_INFLOW" END)
        - MAX(CASE WHEN "DATE" = '2022-12-31' THEN "AGI_INFLOW" END) )
        /  MAX(CASE WHEN "DATE" = '2022-12-31' THEN "AGI_INFLOW" END) * 100
        AS "GROSS_INCOME_INFLOW_PCT_CHANGE_2023"
    FROM agi_by_year
),

/* 2.  House Price Index – seasonally adjusted, purchase-only, for Phoenix CBSA */
hpi_monthly AS (
    SELECT
        "DATE",
        "VALUE" AS "HPI_VALUE"
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_TIMESERIES
    WHERE "GEO_ID"  = 'geoId/C38060'   -- Phoenix-Mesa-Scottsdale, AZ Metro Area
      AND "VARIABLE" = 'FHFA_HPI_traditional_purchase-only_monthly_SA'
      AND "DATE" IN ('2023-01-31', '2023-12-31')
),

hpi_pct_change AS (
    SELECT
        ( MAX(CASE WHEN "DATE" = '2023-12-31' THEN "HPI_VALUE" END)
        - MAX(CASE WHEN "DATE" = '2023-01-31' THEN "HPI_VALUE" END) )
        /  MAX(CASE WHEN "DATE" = '2023-01-31' THEN "HPI_VALUE" END) * 100
        AS "PURCHASE_ONLY_HPI_SA_PCT_CHANGE_2023"
    FROM hpi_monthly
)

/* 3.  Final result */
SELECT 
    a."GROSS_INCOME_INFLOW_PCT_CHANGE_2023",
    h."PURCHASE_ONLY_HPI_SA_PCT_CHANGE_2023"
FROM agi_pct_change a
CROSS JOIN hpi_pct_change h;