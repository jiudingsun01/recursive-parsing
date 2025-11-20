/*--------------------------------------------------------------
  % CHANGE (2023) –  GROSS INCOME INFLOW  &  SA PURCHASE-ONLY HPI
  Phoenix-Mesa-Scottsdale, AZ Metro Area  (CBSA GEO_ID = geoId/C38060)
----------------------------------------------------------------*/

WITH

/* 1.  Get the GEO_ID for Phoenix-Mesa-Scottsdale, AZ Metro Area (CBSA) */
phoenix_cbsa AS (
    SELECT 'geoId/C38060' AS cbsa_geo_id        -- Phoenix-Mesa-Scottsdale, AZ Metro Area
),

/* 2.  List all counties contained in that CBSA (they will hold IRS data) */
phoenix_counties AS (
    SELECT "RELATED_GEO_ID" AS county_geo_id
    FROM US_REAL_ESTATE.CYBERSYN.GEOGRAPHY_RELATIONSHIPS r
    JOIN phoenix_cbsa c
      ON r."GEO_ID" = c.cbsa_geo_id
    WHERE r."RELATIONSHIP_TYPE" = 'Contains'
      AND r."RELATED_LEVEL"      = 'County'
),

/* 3.  Identify IRS variables that capture TOTAL adjusted-gross-income INFLOW (USD) */
irs_agi_vars AS (
    SELECT "VARIABLE"
    FROM US_REAL_ESTATE.CYBERSYN.IRS_MIGRATION_BY_CHARACTERISTIC_ATTRIBUTES
    WHERE "RETURN_GROUP"   = 'Inflow Returns'
      AND "INCOME_BRACKET" = 'All AGI classes'
      AND "UNIT"           = 'USD'
),

/* 4.  Aggregate AGI inflow for Phoenix CBSA – county sums, annual values */
irs_agi_2022_2023 AS (
    SELECT 
        t."DATE",
        SUM(t."VALUE") AS agi_value
    FROM US_REAL_ESTATE.CYBERSYN.IRS_MIGRATION_BY_CHARACTERISTIC_TIMESERIES t
    JOIN phoenix_counties pc
      ON t."GEO_ID" = pc.county_geo_id
    JOIN irs_agi_vars v
      ON t."VARIABLE" = v."VARIABLE"
    WHERE t."DATE" IN ('2022-12-31','2023-12-31')   -- start (end-2022) & end (end-2023)
    GROUP BY t."DATE"
),

agi_start_end AS (       -- pick start & end values
    SELECT
        MIN(CASE WHEN "DATE" = '2022-12-31' THEN agi_value END) AS agi_start,
        MIN(CASE WHEN "DATE" = '2023-12-31' THEN agi_value END) AS agi_end
    FROM irs_agi_2022_2023
),

agi_pct_change AS (
    SELECT 
        100 * (agi_end - agi_start) / agi_start AS agi_pct_change
    FROM agi_start_end
),

/* 5.  Identify the FHFA variable for PURCHASE-ONLY, MONTHLY, SEASONALLY-ADJUSTED HPI */
hpi_var AS (
    SELECT "VARIABLE"
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_ATTRIBUTES
    WHERE "INDEX_TYPE"          = 'purchase-only'
      AND "FREQUENCY"           = 'MONTHLY'
      AND "SEASONALLY_ADJUSTED" = TRUE
      AND "PROPERTY_CLASSIFICATION" = 'traditional'
    LIMIT 1                     -- only one such variable
),

/* 6.  Pull 2023 monthly HPI for the CBSA */
hpi_2023 AS (
    SELECT 
        t."DATE",
        t."VALUE"::FLOAT AS hpi_value
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_TIMESERIES t
    JOIN hpi_var v
      ON t."VARIABLE" = v."VARIABLE"
    JOIN phoenix_cbsa c
      ON t."GEO_ID" = c.cbsa_geo_id
    WHERE t."DATE" BETWEEN '2023-01-01' AND '2023-12-31'
),

hpi_start_end AS (       -- first & last month present in 2023
    SELECT
        (SELECT hpi_value FROM hpi_2023 ORDER BY "DATE" ASC  LIMIT 1)  AS hpi_start,
        (SELECT hpi_value FROM hpi_2023 ORDER BY "DATE" DESC LIMIT 1)  AS hpi_end
),

hpi_pct_change AS (
    SELECT 
        100 * (hpi_end - hpi_start) / hpi_start AS hpi_pct_change
    FROM hpi_start_end
)

/* 7.  Final combined output */
SELECT 
    a.agi_pct_change  AS "GROSS_INCOME_INFLOW_PCT_CHANGE_2023",
    h.hpi_pct_change  AS "PURCHASE_ONLY_HPI_SA_PCT_CHANGE_2023"
FROM agi_pct_change a
CROSS JOIN hpi_pct_change h;