/*--------------------------------------------------------------------
  % change in (1) gross income inflow (Adjusted Gross Income) and
  (2) seasonally-adjusted purchase-only FHFA HPI
  for the Phoenix–Mesa-Scottsdale, AZ Metro Area
  between the beginning and end of calendar-year 2023
--------------------------------------------------------------------*/
WITH
/* ---------------------------------------------------------------
   Counties contained in the Phoenix–Mesa–Scottsdale, AZ CBSA
---------------------------------------------------------------- */
phoenix_counties AS (
    SELECT
        "RELATED_GEO_ID" AS "COUNTY_GEO_ID"
    FROM US_REAL_ESTATE.CYBERSYN.GEOGRAPHY_RELATIONSHIPS
    WHERE "GEO_ID"            = 'geoId/C38060'  -- Phoenix–Mesa–Scottsdale, AZ Metro Area
      AND "RELATIONSHIP_TYPE" = 'Contains'
      AND "RELATED_LEVEL"     = 'County'
),
/* ---------------------------------------------------------------
   Adjusted-Gross-Income inflows INTO those counties
---------------------------------------------------------------- */
agi_inflow AS (
    SELECT
        "DATE",
        SUM("VALUE") AS "AGI_INFLOW"
    FROM US_REAL_ESTATE.CYBERSYN.IRS_ORIGIN_DESTINATION_MIGRATION_TIMESERIES
    WHERE "VARIABLE_NAME" = 'Adjusted Gross Income'
      AND "SUPPRESSED"    = 0
      AND "TO_GEO_ID" IN (SELECT "COUNTY_GEO_ID" FROM phoenix_counties)
      AND "DATE" IN ('2022-12-31', '2023-12-31')
    GROUP BY "DATE"
),
agi_pivot AS (
    SELECT
        MAX(CASE WHEN "DATE" = '2022-12-31' THEN "AGI_INFLOW" END) AS "AGI_2022",
        MAX(CASE WHEN "DATE" = '2023-12-31' THEN "AGI_INFLOW" END) AS "AGI_2023"
    FROM agi_inflow
),
/* ---------------------------------------------------------------
   Seasonally-adjusted purchase-only FHFA HPI values
---------------------------------------------------------------- */
hpi_vals AS (
    SELECT
        "DATE",
        "VALUE" AS "HPI"
    FROM US_REAL_ESTATE.CYBERSYN.FHFA_HOUSE_PRICE_TIMESERIES
    WHERE "GEO_ID"   = 'geoId/C38060'                       -- Phoenix–Mesa–Scottsdale, AZ Metro Area
      AND "VARIABLE" = 'FHFA_HPI_traditional_purchase-only_monthly_SA'
      AND "DATE" IN ('2023-01-31', '2023-12-31')
),
hpi_pivot AS (
    SELECT
        MAX(CASE WHEN "DATE" = '2023-01-31' THEN "HPI" END) AS "HPI_JAN_2023",
        MAX(CASE WHEN "DATE" = '2023-12-31' THEN "HPI" END) AS "HPI_DEC_2023"
    FROM hpi_vals
)
/* ---------------------------------------------------------------
   Final percent-change calculations
---------------------------------------------------------------- */
SELECT
    ROUND( (agi."AGI_2023" - agi."AGI_2022") / agi."AGI_2022" * 100 , 4 )
        AS "PCT_CHANGE_AGI_INFLOW_2023",
    ROUND( (hpi."HPI_DEC_2023" - hpi."HPI_JAN_2023") / hpi."HPI_JAN_2023" * 100 , 4 )
        AS "PCT_CHANGE_HPI_PURCHASE_ONLY_SA_2023"
FROM agi_pivot agi
CROSS JOIN hpi_pivot hpi;