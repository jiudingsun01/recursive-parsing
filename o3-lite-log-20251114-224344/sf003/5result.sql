WITH population AS (
    /* 1.  Pull 5-Year ACS total population estimates for all ZIP Code Tabulation Areas (ZCTAs)
          Keep 2014-2020 so we can calculate 2015-2020 growth (needs prior-year value) */
    SELECT
        "GEO_ID",
        YEAR("DATE")          AS "YEAR",
        CAST("VALUE" AS FLOAT) AS "POPULATION"
    FROM GLOBAL_GOVERNMENT.CYBERSYN.AMERICAN_COMMUNITY_SURVEY_TIMESERIES
    WHERE "VARIABLE" = 'B01003_001E_5YR'        -- Total population, 5-Year estimate
      AND "GEO_ID" LIKE 'zip/%'
      AND YEAR("DATE") BETWEEN 2014 AND 2020
), pop_growth AS (
    /* 2.  Compute year-over-year growth rates */
    SELECT
        p."GEO_ID",
        p."YEAR",
        p."POPULATION",
        LAG(p."POPULATION") OVER (PARTITION BY p."GEO_ID" ORDER BY p."YEAR") AS "PREV_POPULATION"
    FROM population p
), growth_filtered AS (
    /* 3.  Keep years 2015-2020, ensure prior year present, and apply population >= 25,000 filter */
    SELECT
        g."GEO_ID",
        g."YEAR",
        g."POPULATION",
        g."PREV_POPULATION",
        100.0 * (g."POPULATION" - g."PREV_POPULATION") / g."PREV_POPULATION" AS "GROWTH_PCT"
    FROM pop_growth g
    WHERE g."YEAR" BETWEEN 2015 AND 2020
      AND g."PREV_POPULATION" IS NOT NULL
      AND g."POPULATION" >= 25000
), zip_state_map AS (
    /* 4.  Map each ZCTA (zip/XXXXX) to its containing state */
    SELECT
        rel."RELATED_GEO_ID"        AS "ZIP_GEO_ID",
        rel."GEO_ID"                AS "STATE_GEO_ID"
    FROM GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_RELATIONSHIPS rel
    WHERE rel."RELATED_LEVEL" = 'CensusZipCodeTabulationArea'
      AND rel."LEVEL"        = 'State'
      AND rel."RELATIONSHIP_TYPE" = 'Contains'
), state_abbrev AS (
    /* 5.  Get 2-letter USPS state abbreviation from geography index */
    SELECT
        gi."GEO_ID"                                           AS "STATE_GEO_ID",
        RIGHT(gi."ISO_3166_2_CODE", 2)                        AS "STATE_ABBR"
    FROM GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_INDEX gi
    WHERE gi."LEVEL" = 'State'
)
, growth_with_state AS (
    SELECT
        gf."YEAR",
        SPLIT_PART(gf."GEO_ID", '/', 2)            AS "ZIP_CODE",
        sa."STATE_ABBR",
        gf."GROWTH_PCT"
    FROM growth_filtered gf
    JOIN zip_state_map zsm
      ON zsm."ZIP_GEO_ID" = gf."GEO_ID"
    JOIN state_abbrev sa
      ON sa."STATE_GEO_ID" = zsm."STATE_GEO_ID"
)
, ranked AS (
    /* 6.  Rank ZIPs by growth rate within each year */
    SELECT
        gw."YEAR",
        gw."ZIP_CODE",
        gw."STATE_ABBR",
        gw."GROWTH_PCT",
        ROW_NUMBER() OVER (PARTITION BY gw."YEAR" ORDER BY gw."GROWTH_PCT" DESC) AS rn
    FROM growth_with_state gw
)
-- 7.  Select the 2nd-highest growth ZIP for each year 2015-2020
SELECT
    "YEAR",
    "ZIP_CODE",
    "STATE_ABBR",
    ROUND("GROWTH_PCT", 4) AS "ANNUAL_GROWTH_RATE_PERCENT"
FROM ranked
WHERE rn = 2
ORDER BY "YEAR";