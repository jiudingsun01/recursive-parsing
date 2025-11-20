WITH phoenix_counties AS (   /* 1. Counties within the Phoenix–Mesa–Scottsdale, AZ CBSA (geoId/C38060) */
    SELECT DISTINCT
           "RELATED_GEO_ID" AS "COUNTY_GEO_ID"
    FROM   US_REAL_ESTATE.CYBERSYN.GEOGRAPHY_RELATIONSHIPS
    WHERE  "GEO_ID"            = 'geoId/C38060'     /* Phoenix–Mesa–Scottsdale, AZ Metro Area */
      AND  "RELATED_LEVEL"     = 'County'
      AND  "RELATIONSHIP_TYPE" = 'Contains'
),

/* 2. Gross-income (AGI) inflow into the Phoenix counties */
agi_inflow AS (
    SELECT 
        "DATE",
        SUM("VALUE") AS "AGI_VALUE"
    FROM   US_REAL_ESTATE.CYBERSYN.IRS_ORIGIN_DESTINATION_MIGRATION_TIMESERIES
    WHERE  "VARIABLE_NAME" = 'Adjusted Gross Income'               /* gross-income measure */
      AND  "TO_GEO_ID"     IN (SELECT "COUNTY_GEO_ID" FROM phoenix_counties)
      AND  "VALUE"         IS NOT NULL
      AND  "DATE" BETWEEN '2023-01-01' AND '2023-12-31'
    GROUP  BY "DATE"
),

agi_change AS (                       /* 3. Pick first and last observation within 2023 */
    SELECT
        FIRST_VALUE("AGI_VALUE")  OVER (ORDER BY "DATE") AS "AGI_JAN",
        LAST_VALUE("AGI_VALUE")   OVER (ORDER BY "DATE" ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS "AGI_DEC"
    FROM agi_inflow
    LIMIT 1
),

/* 4. Identify the seasonally-adjusted, purchase-only FHFA HPI variable (monthly) */
hpi_var AS (
    SELECT "VARIABLE"
    FROM   US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_ATTRIBUTES
    WHERE  "PROPERTY_CLASSIFICATION" = 'traditional'
      AND  "INDEX_TYPE"              = 'purchase-only'
      AND  "FREQUENCY"               = 'MONTHLY'
      AND  "SEASONALLY_ADJUSTED"     = TRUE
    ORDER BY "VARIABLE"
    LIMIT 1
),

/* 5. HPI values for Jan-23 & Dec-23 */
hpi_vals AS (
    SELECT 
        "DATE",
        "VALUE"::FLOAT AS "HPI_VALUE"
    FROM   US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_TIMESERIES
    WHERE  "GEO_ID"   = 'geoId/C38060'                      /* Phoenix–Mesa–Scottsdale, AZ */
      AND  "VARIABLE" = (SELECT "VARIABLE" FROM hpi_var)
      AND  "DATE" IN ('2023-01-31','2023-12-31')
),

hpi_change AS (                        /* 6. Pivot HPI values */
    SELECT
        MAX(CASE WHEN "DATE" = '2023-01-31' THEN "HPI_VALUE" END) AS "HPI_JAN",
        MAX(CASE WHEN "DATE" = '2023-12-31' THEN "HPI_VALUE" END) AS "HPI_DEC"
    FROM   hpi_vals
)

/* 7. Compute percentage changes */
SELECT 
    'Gross Income Inflow (AGI)' AS "METRIC",
    ROUND( (agi."AGI_DEC" - agi."AGI_JAN") / NULLIF(agi."AGI_JAN",0) * 100 , 4 ) AS "PERCENT_CHANGE_2023"
FROM   agi_change agi

UNION ALL

SELECT 
    'FHFA Purchase-Only HPI (SA)' AS "METRIC",
    ROUND( (hpi."HPI_DEC" - hpi."HPI_JAN") / NULLIF(hpi."HPI_JAN",0) * 100 , 4 ) AS "PERCENT_CHANGE_2023"
FROM   hpi_change hpi;