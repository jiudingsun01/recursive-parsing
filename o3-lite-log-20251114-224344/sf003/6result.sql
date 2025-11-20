WITH pop AS (
    /* 5-Year ACS total population estimates for each ZCTA and year */
    SELECT
        "GEO_ID",
        YEAR("DATE")                          AS "YEAR",
        TRY_TO_DOUBLE("VALUE")                AS "POP"
    FROM GLOBAL_GOVERNMENT.CYBERSYN.AMERICAN_COMMUNITY_SURVEY_TIMESERIES
    WHERE "VARIABLE" = 'B01003_001E_5YR'      -- total population, 5-Year estimate
      AND "GEO_ID" LIKE 'zip/%'
      AND YEAR("DATE") BETWEEN 2014 AND 2020
), pop_growth AS (
    /* year-over-year growth (%) for 2015-2020; keep ZCTAs with ≥25,000 pop in current year */
    SELECT
        cur."GEO_ID",
        cur."YEAR",
        cur."POP",
        prev."POP"                                             AS "POP_PREV",
        100.0 * (cur."POP" - prev."POP")/NULLIF(prev."POP",0)  AS "GROWTH_PCT"
    FROM pop cur
    JOIN pop prev
      ON cur."GEO_ID" = prev."GEO_ID"
     AND cur."YEAR"   = prev."YEAR" + 1
    WHERE cur."POP" >= 25000
), ranked AS (
    /* rank growth within each year */
    SELECT
        pg.*,
        ROW_NUMBER() OVER (PARTITION BY pg."YEAR" ORDER BY pg."GROWTH_PCT" DESC) AS "RN"
    FROM pop_growth pg
), zcta_state AS (
    /* map each ZCTA to state abbreviation */
    SELECT
        gr."GEO_ID"                             AS "ZIP_GEO_ID",
        SUBSTR(si."ISO_3166_2_CODE", 4)         AS "STATE_ABBR"
    FROM GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_RELATIONSHIPS gr
    JOIN GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_INDEX      si
      ON si."GEO_ID" = gr."RELATED_GEO_ID"
    WHERE gr."RELATED_LEVEL"     = 'State'
      AND gr."RELATIONSHIP_TYPE" = 'Contains'
      AND gr."GEO_ID" LIKE 'zip/%'
)
SELECT
    r."YEAR",
    SUBSTR(r."GEO_ID", 5)            AS "ZIP_CODE",
    zs."STATE_ABBR",
    ROUND(r."GROWTH_PCT", 4)         AS "ANNUAL_GROWTH_RATE_PCT"
FROM ranked r
LEFT JOIN zcta_state zs
  ON zs."ZIP_GEO_ID" = r."GEO_ID"
WHERE r."RN" = 2
  AND r."YEAR" BETWEEN 2015 AND 2020
ORDER BY r."YEAR";