WITH pop AS (                                   -- 1.  ACS 5-Year population by ZIP & year
    SELECT
        "GEO_ID",
        CAST(TO_CHAR("DATE", 'YYYY') AS INTEGER)            AS "YEAR",
        CAST("VALUE" AS FLOAT)                              AS population
    FROM GLOBAL_GOVERNMENT.CYBERSYN.AMERICAN_COMMUNITY_SURVEY_TIMESERIES
    WHERE "VARIABLE" = 'B01003_001E_5YR'                    -- total population, 5-YR estimate
      AND "GEO_ID"  LIKE 'zip/%'
      AND TO_CHAR("DATE", 'YYYY') BETWEEN '2014' AND '2020' -- need t-1 for growth calc
), growth AS (                                -- 2.  Year-over-year growth rate
    SELECT
        curr."GEO_ID",
        curr."YEAR",
        (curr.population - prev.population)
        / NULLIF(prev.population, 0) * 100                    AS growth_rate,
        curr.population
    FROM pop  curr
    JOIN pop  prev
      ON  curr."GEO_ID" = prev."GEO_ID"
      AND curr."YEAR"   = prev."YEAR" + 1
    WHERE curr.population >= 25000                            -- population threshold
      AND curr."YEAR" BETWEEN 2015 AND 2020
), ranked AS (                               -- 3.  Rank ZIPs by growth within each year
    SELECT
        g.*,
        ROW_NUMBER() OVER (PARTITION BY g."YEAR"
                           ORDER BY g.growth_rate DESC) AS rn
    FROM growth g
), second_highest AS (                       -- 4.  Keep 2nd-highest growth per year
    SELECT *
    FROM   ranked
    WHERE  rn = 2
), zip_to_state AS (                         -- 5.  Map ZIP to containing state
    SELECT
        gr."RELATED_GEO_ID"  AS zip_geo_id,        -- e.g., zip/12345
        gr."GEO_ID"          AS state_geo_id       -- e.g., geoId/06
    FROM GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_RELATIONSHIPS gr
    WHERE gr."RELATIONSHIP_TYPE" = 'Contains'
      AND gr."LEVEL"          = 'State'
      AND gr."RELATED_LEVEL"  = 'CensusZipCodeTabulationArea'
), state_abbrev AS (                        -- 6.  Derive 2-letter state abbreviation
    SELECT
        gi."GEO_ID",
        REGEXP_SUBSTR(gi."ISO_3166_2_CODE", 'US-(..)', 1, 1, 'e', 1) AS state_abbrev
    FROM GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_INDEX gi
    WHERE gi."LEVEL" = 'State'
)

-- 7.  Final result
SELECT
    sh."YEAR",
    REPLACE(sh."GEO_ID", 'zip/', '')               AS "ZIP_CODE",
    sa.state_abbrev                                AS "STATE",
    ROUND(sh.growth_rate, 4)                       AS "ANNUAL_GROWTH_RATE_PERCENT"
FROM   second_highest     sh
LEFT JOIN zip_to_state    zs ON zs.zip_geo_id   = sh."GEO_ID"
LEFT JOIN state_abbrev    sa ON sa."GEO_ID"     = zs.state_geo_id
ORDER BY sh."YEAR";