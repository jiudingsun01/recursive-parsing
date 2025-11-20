/*---------------------------------------------------------------------------------
  PERCENT CHANGE (2023) – PHOENIX–MESA–SCOTTSDALE, AZ METRO AREA  (geoId/C38060)

  1) Gross Income Inflow
     • Source: IRS_MIGRATION_BY_CHARACTERISTIC_TIMESERIES
     • Definition: “Inflow Returns – adjusted gross income …” (all USD vars)
     • Data exist only at county (and state) level, so:
           – Get all counties contained in the CBSA (GEOGRAPHY_RELATIONSHIPS)
           – Sum county-level inflow AGI for 2022-12-31 and 2023-12-31
     • Compute %Δ between 2022 and 2023 year-end totals.

  2) Seasonally-Adjusted Purchase-Only FHFA HPI
     • Source: FHFA_HOUSE_PRICE_TIMESERIES joined to FHFA_HOUSE_PRICE_ATTRIBUTES
     • Filter:   – GEO_ID = CBSA
                – purchase-only index_type
                – monthly, seasonally adjusted
     • Use first (Jan-2023) and last (Dec-2023) month of 2023.
     • Compute %Δ.

  Output:
     METRIC                                             | PERCENT_CHANGE_2023
---------------------------------------------------------------------------------*/
WITH cbsa_counties AS (   /* all counties inside Phoenix-Mesa-Scottsdale, AZ CBSA */
    SELECT DISTINCT "RELATED_GEO_ID" AS county_geo_id
    FROM US_REAL_ESTATE.CYBERSYN.GEOGRAPHY_RELATIONSHIPS
    WHERE     "GEO_ID"          = 'geoId/C38060'      -- CBSA id
          AND "RELATIONSHIP_TYPE" = 'Contains'
          AND "RELATED_LEVEL"     = 'County'
),
agi_raw AS (              /* county-level inflow AGI, USD */
    SELECT 
        t."DATE",
        t."VALUE"::FLOAT AS agi_usd
    FROM US_REAL_ESTATE.CYBERSYN.IRS_MIGRATION_BY_CHARACTERISTIC_TIMESERIES t
    JOIN US_REAL_ESTATE.CYBERSYN.IRS_MIGRATION_BY_CHARACTERISTIC_ATTRIBUTES a
      ON t."VARIABLE" = a."VARIABLE"
    WHERE t."GEO_ID" IN (SELECT county_geo_id FROM cbsa_counties)
      AND a."RETURN_GROUP"   = 'Inflow Returns'
      AND a."UNIT"           = 'USD'
      AND a."INCOME_BRACKET" = 'All AGI classes'
      AND a."AGE_GROUP"      = 'All Ages'
      AND YEAR(t."DATE") IN (2022, 2023)
),
agi_yearly AS (           /* sum across counties per year-end */
    SELECT 
        YEAR("DATE")                  AS yr,
        SUM(agi_usd)                  AS total_agi
    FROM agi_raw
    WHERE MONTH("DATE") = 12 AND DAY("DATE") = 31     -- ensure year-end observation
    GROUP BY yr
),
agi_pct AS (
    SELECT 
        (MAX(CASE WHEN yr = 2023 THEN total_agi END) -
         MAX(CASE WHEN yr = 2022 THEN total_agi END))
        / NULLIF(MAX(CASE WHEN yr = 2022 THEN total_agi END),0) * 100
        AS pct_change
    FROM agi_yearly
    HAVING COUNT(*) = 2
),
hpi_raw AS (              /* monthly SA purchase-only HPI for CBSA */
    SELECT 
        t."DATE",
        t."VALUE"::FLOAT AS hpi_val,
        ROW_NUMBER() OVER (ORDER BY t."DATE" ASC)  AS rn_asc,
        ROW_NUMBER() OVER (ORDER BY t."DATE" DESC) AS rn_desc
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_TIMESERIES t
    JOIN US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_ATTRIBUTES a
      ON t."VARIABLE" = a."VARIABLE"
    WHERE t."GEO_ID" = 'geoId/C38060'
      AND a."INDEX_TYPE"         = 'purchase-only'
      AND a."SEASONALLY_ADJUSTED"= TRUE
      AND a."FREQUENCY"          = 'MONTHLY'
      AND YEAR(t."DATE") = 2023
),
hpi_first_last AS (
    SELECT 
        MAX(CASE WHEN rn_asc  = 1 THEN hpi_val END) AS jan_val,
        MAX(CASE WHEN rn_desc = 1 THEN hpi_val END) AS dec_val
    FROM hpi_raw
),
hpi_pct AS (
    SELECT 
        (dec_val - jan_val) / NULLIF(jan_val,0) * 100 AS pct_change
    FROM hpi_first_last
)

SELECT 'Gross Income Inflow (AGI)'                       AS "METRIC",
       ROUND(agi_pct.pct_change,4)                       AS "PERCENT_CHANGE_2023"
FROM agi_pct

UNION ALL

SELECT 'FHFA HPI Purchase-Only SA'                       AS "METRIC",
       ROUND(hpi_pct.pct_change,4)                       AS "PERCENT_CHANGE_2023"
FROM hpi_pct;