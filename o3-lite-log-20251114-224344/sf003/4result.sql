WITH pop AS (   -- 5-Year ACS total population for ZIP Code Tabulation Areas
    SELECT
        "GEO_ID",
        YEAR("DATE")      AS "YEAR",
        CAST("VALUE" AS FLOAT) AS population
    FROM GLOBAL_GOVERNMENT.CYBERSYN.AMERICAN_COMMUNITY_SURVEY_TIMESERIES
    WHERE "VARIABLE" = 'B01003_001E_5YR'       -- Total population (5-Year estimate)
      AND YEAR("DATE") BETWEEN 2014 AND 2020   -- need 2014-2020 to create 2015-2020 growth
      AND "UNIT" = 'Count'
), pop_with_prev AS (      -- bring in previous year population to compute growth
    SELECT
        p.*,
        LAG(population) OVER (PARTITION BY "GEO_ID" ORDER BY "YEAR") AS prev_pop
    FROM pop p
), growth AS (             -- calculate annual growth rates
    SELECT
        "GEO_ID",
        "YEAR",
        population,
        prev_pop,
        100.0 * (population - prev_pop) / NULLIF(prev_pop,0) AS growth_rate
    FROM pop_with_prev
    WHERE prev_pop IS NOT NULL           -- ensure we have prior year
      AND "YEAR" BETWEEN 2015 AND 2020   -- growth rates for 2015-2020
      AND population >= 25000            -- only ZCTAs with ≥25k people in the year
), ranked AS (            -- rank growth rates within each year
    SELECT
        g.*,
        DENSE_RANK() OVER (PARTITION BY "YEAR" ORDER BY growth_rate DESC) AS rnk
    FROM growth g
), second_highest AS (    -- keep 2nd-highest growth rate per year
    SELECT * 
    FROM ranked
    WHERE rnk = 2
), state_lookup AS (      -- map ZIP -> State abbreviation
    SELECT
        rel."RELATED_GEO_ID"                         AS zip_geo_id,
        SUBSTR(st."ISO_3166_2_CODE",4,2)            AS state_abbr
    FROM GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_RELATIONSHIPS rel
    JOIN GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_INDEX          st
          ON st."GEO_ID" = rel."GEO_ID"
    WHERE rel."RELATED_LEVEL"     = 'CensusZipCodeTabulationArea'
      AND rel."RELATIONSHIP_TYPE" = 'Contains'
      AND st."LEVEL"              = 'State'
)
SELECT
    sh."YEAR",
    REGEXP_REPLACE(sh."GEO_ID", '^zip/', '')      AS "ZIP_CODE",
    sl.state_abbr                                 AS "STATE",
    ROUND(sh.growth_rate,4)                       AS "ANNUAL_GROWTH_RATE_PERCENT"
FROM second_highest sh
LEFT JOIN state_lookup sl
       ON sh."GEO_ID" = sl.zip_geo_id
ORDER BY sh."YEAR";