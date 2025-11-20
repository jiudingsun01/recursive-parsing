WITH pop AS (
    /* 1. Pull 5-Year ACS total population estimates for ZIP Code Tabulation Areas
          Keep the 2014-2020 series (need 2014 as the base for 2015 growth).        */
    SELECT
        "GEO_ID",
        CAST(LEFT("DATE", 4) AS INT)            AS "YEAR",
        CAST("VALUE"       AS FLOAT)            AS "POPULATION"
    FROM GLOBAL_GOVERNMENT.CYBERSYN.AMERICAN_COMMUNITY_SURVEY_TIMESERIES
    WHERE "VARIABLE" = 'B01003_001E_5YR'            -- Total population, 5-Year estimate
      AND "GEO_ID"  LIKE 'zip/%'
      AND "DATE" BETWEEN '2014-01-01' AND '2020-12-31'
), pop_with_prev AS (
    /* 2. Add previous-year population to compute growth. */
    SELECT
        p.*,
        LAG(p."POPULATION") OVER (PARTITION BY p."GEO_ID" ORDER BY p."YEAR") AS "PREV_POP"
    FROM pop p
), growth AS (
    /* 3. Calculate annual growth rates, keep required years & population ≥ 25,000 */
    SELECT
        "GEO_ID",
        "YEAR",
        "POPULATION",
        ("POPULATION" - "PREV_POP") / "PREV_POP" * 100  AS "GROWTH_RATE_PCT"
    FROM pop_with_prev
    WHERE "YEAR" BETWEEN 2015 AND 2020
      AND "POPULATION" >= 25000
      AND "PREV_POP" IS NOT NULL
), state_xwalk AS (
    /* 4. Map ZIPs to state GEO_IDs (States “contain” ZIP CZCTAs) */
    SELECT
        gr."RELATED_GEO_ID"  AS "ZIP_GEO_ID",
        gr."GEO_ID"          AS "STATE_GEO_ID"
    FROM GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_RELATIONSHIPS gr
    WHERE gr."RELATED_LEVEL"      = 'CensusZipCodeTabulationArea'
      AND gr."LEVEL"              = 'State'
      AND gr."RELATIONSHIP_TYPE"  = 'Contains'
), state_abbrev AS (
    /* 5. Get state postal abbreviations from GEO_ID → ISO_3166_2_CODE (= 'US-CA', etc.) */
    SELECT
        gi."GEO_ID"                                            AS "STATE_GEO_ID",
        SUBSTR(gi."ISO_3166_2_CODE", 4)                        AS "STATE_ABBR"
    FROM GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_INDEX gi
    WHERE gi."LEVEL" = 'State'
), growth_with_state AS (
    /* 6. Attach state abbreviations and extract 5-digit ZIP codes */
    SELECT
        g."YEAR",
        SPLIT_PART(g."GEO_ID", '/', 2)              AS "ZIP_CODE",
        sa."STATE_ABBR",
        g."GROWTH_RATE_PCT"
    FROM growth g
    LEFT JOIN state_xwalk sx   ON sx."ZIP_GEO_ID"   = g."GEO_ID"
    LEFT JOIN state_abbrev sa  ON sa."STATE_GEO_ID" = sx."STATE_GEO_ID"
), ranked AS (
    /* 7. Rank ZIPs by growth rate per year, pick the 2nd highest */
    SELECT
        gw."YEAR",
        gw."ZIP_CODE",
        gw."STATE_ABBR",
        gw."GROWTH_RATE_PCT",
        DENSE_RANK() OVER (PARTITION BY gw."YEAR" ORDER BY gw."GROWTH_RATE_PCT" DESC) AS "RNK"
    FROM growth_with_state gw
)
SELECT
    "YEAR",
    "ZIP_CODE"                                  AS "ZIP",
    "STATE_ABBR"                                AS "STATE",
    ROUND("GROWTH_RATE_PCT", 4)                 AS "ANNUAL_GROWTH_RATE_PERCENT"
FROM ranked
WHERE "RNK" = 2
ORDER BY "YEAR";