WITH
/* ----------------------------------------------------------------------
 1.  GROSS INCOME INFLOW – identify variable & collect 2022-12-31 and 2023-12-31
---------------------------------------------------------------------- */
irs_var AS (
    SELECT "VARIABLE"
    FROM US_REAL_ESTATE.CYBERSYN.IRS_MIGRATION_BY_CHARACTERISTIC_ATTRIBUTES
    WHERE "RETURN_GROUP"   = 'Inflow Returns'
      AND "AGE_GROUP"      = 'All Ages'
      AND "INCOME_BRACKET" = 'All AGI classes'
      AND "UNIT"           = 'USD'
),
irs_vals AS (
    SELECT 
        t."DATE",
        CAST(t."VALUE" AS FLOAT) AS value
    FROM US_REAL_ESTATE.CYBERSYN.IRS_MIGRATION_BY_CHARACTERISTIC_TIMESERIES t
    JOIN irs_var v
      ON t."VARIABLE" = v."VARIABLE"
    WHERE t."GEO_ID" = 'geoId/C38060'                             -- Phoenix-Mesa-Scottsdale, AZ Metro Area
      AND t."DATE" IN ('2022-12-31','2023-12-31')
),
irs_pct_change AS (
    SELECT
        ( MAX(CASE WHEN "DATE" = '2023-12-31' THEN value END)
        - MAX(CASE WHEN "DATE" = '2022-12-31' THEN value END)
        ) / NULLIF( MAX(CASE WHEN "DATE" = '2022-12-31' THEN value END), 0) * 100
        AS pct_change
    FROM irs_vals
)

/* ----------------------------------------------------------------------
 2.  FHFA SEASONALLY-ADJUSTED PURCHASE-ONLY HPI – Jan 31 2023 vs Dec 31 2023
---------------------------------------------------------------------- */
,hpi_var AS (
    SELECT "VARIABLE"
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_ATTRIBUTES
    WHERE "PROPERTY_CLASSIFICATION" = 'traditional'
      AND "INDEX_TYPE"              = 'purchase-only'
      AND "FREQUENCY"               = 'MONTHLY'
      AND "SEASONALLY_ADJUSTED"     = TRUE
),
hpi_vals AS (
    SELECT 
        t."DATE",
        CAST(t."VALUE" AS FLOAT) AS value
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_TIMESERIES t
    JOIN hpi_var v
      ON t."VARIABLE" = v."VARIABLE"
    WHERE t."GEO_ID" = 'geoId/C38060'                             -- Phoenix-Mesa-Scottsdale, AZ Metro Area
      AND t."DATE" IN ('2023-01-31','2023-12-31')
),
hpi_pct_change AS (
    SELECT
        ( MAX(CASE WHEN "DATE" = '2023-12-31' THEN value END)
        - MAX(CASE WHEN "DATE" = '2023-01-31' THEN value END)
        ) / NULLIF( MAX(CASE WHEN "DATE" = '2023-01-31' THEN value END), 0) * 100
        AS pct_change
    FROM hpi_vals
)

/* ----------------------------------------------------------------------
 3.  FINAL RESULT
---------------------------------------------------------------------- */
SELECT 
    'Gross Income Inflow (Adjusted Gross Income)' AS "METRIC",
    ROUND(pct_change, 4)                          AS "PERCENT_CHANGE_2023"
FROM irs_pct_change

UNION ALL

SELECT 
    'Seasonally-Adjusted Purchase-Only HPI'       AS "METRIC",
    ROUND(pct_change, 4)                          AS "PERCENT_CHANGE_2023"
FROM hpi_pct_change;