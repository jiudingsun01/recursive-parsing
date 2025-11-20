WITH phoenix_counties AS (                       -- counties inside the Phoenix-Mesa-Scottsdale, AZ CBSA (geoId/C38060)
    SELECT DISTINCT "RELATED_GEO_ID" AS county_geo_id
    FROM US_REAL_ESTATE.CYBERSYN.GEOGRAPHY_RELATIONSHIPS
    WHERE "GEO_ID" = 'geoId/C38060'
      AND "RELATED_LEVEL" = 'County'
      AND "RELATIONSHIP_TYPE" = 'Contains'
),

/* ----------------  GROSS INCOME INFLOW (IRS)  ---------------- */
inflow_variable AS (                             -- select the “gross income inflow” variable (USD, all ages, all AGI, Year 2)
    SELECT MIN("VARIABLE") AS variable
    FROM US_REAL_ESTATE.CYBERSYN.IRS_MIGRATION_BY_CHARACTERISTIC_ATTRIBUTES
    WHERE "RETURN_GROUP"   = 'Inflow Returns'
      AND "INCOME_BRACKET" = 'All AGI classes'
      AND "AGE_GROUP"      = 'All Ages'
      AND "UNIT"           = 'USD'
      AND "VARIABLE" ILIKE '%Year_2%'
),

inflow_values AS (                               -- sum county-level inflow AGI for 2022-12-31 & 2023-12-31
    SELECT 
        t."DATE",
        SUM(t."VALUE") AS total_inflow_usd
    FROM US_REAL_ESTATE.CYBERSYN.IRS_MIGRATION_BY_CHARACTERISTIC_TIMESERIES t
    JOIN phoenix_counties c
      ON t."GEO_ID" = c.county_geo_id
    CROSS JOIN inflow_variable v
    WHERE t."VARIABLE" = v.variable
      AND t."DATE" IN ('2022-12-31','2023-12-31')
    GROUP BY t."DATE"
),

inflow_pct_change AS (                           -- % change in 2023
    SELECT
        ( MAX(CASE WHEN "DATE" = '2023-12-31' THEN total_inflow_usd END)
        - MAX(CASE WHEN "DATE" = '2022-12-31' THEN total_inflow_usd END) )
        / NULLIF( MAX(CASE WHEN "DATE" = '2022-12-31' THEN total_inflow_usd END) ,0) * 100
        AS gross_income_inflow_pct_change
    FROM inflow_values
),

/* --------  SEASONALLY-ADJUSTED PURCHASE-ONLY HPI (FHFA)  ------- */
hpi_variable AS (                                -- identify SA purchase-only monthly HPI series
    SELECT MIN("VARIABLE") AS variable
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_ATTRIBUTES
    WHERE "PROPERTY_CLASSIFICATION" = 'traditional'
      AND "INDEX_TYPE"             = 'purchase-only'
      AND "FREQUENCY"              = 'MONTHLY'
      AND "SEASONALLY_ADJUSTED"    = TRUE
),

hpi_values AS (                                  -- HPI values for 2023-01-31 & 2023-12-31
    SELECT 
        t."DATE",
        t."VALUE"::FLOAT AS hpi_value
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_TIMESERIES t
    CROSS JOIN hpi_variable v
    WHERE t."VARIABLE" = v.variable
      AND t."GEO_ID"  = 'geoId/C38060'           -- Phoenix-Mesa-Scottsdale, AZ CBSA
      AND t."DATE" IN ('2023-01-31','2023-12-31')
),

hpi_pct_change AS (                              -- % change in 2023
    SELECT
        ( MAX(CASE WHEN "DATE" = '2023-12-31' THEN hpi_value END)
        - MAX(CASE WHEN "DATE" = '2023-01-31' THEN hpi_value END) )
        / NULLIF( MAX(CASE WHEN "DATE" = '2023-01-31' THEN hpi_value END) ,0) * 100
        AS hpi_sa_purchase_only_pct_change
    FROM hpi_values
)

/* -----------------------  FINAL OUTPUT  ----------------------- */
SELECT 
    ROUND(i.gross_income_inflow_pct_change , 4) AS "GROSS_INCOME_INFLOW_PCT_CHANGE_2023",
    ROUND(h.hpi_sa_purchase_only_pct_change, 4) AS "HPI_SA_PURCHASE_ONLY_PCT_CHANGE_2023"
FROM inflow_pct_change i
CROSS JOIN hpi_pct_change h;