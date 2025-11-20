WITH pop AS (
    /* 5-Year ACS total population estimates for all ZIP Code Tabulation Areas */
    SELECT
        "GEO_ID",
        TO_NUMBER("VALUE")              AS population,
        YEAR("DATE")                    AS yr
    FROM GLOBAL_GOVERNMENT.CYBERSYN.AMERICAN_COMMUNITY_SURVEY_TIMESERIES
    WHERE "VARIABLE" = 'B01003_001E_5YR'          -- total population (5-year estimate)
      AND "DATE" BETWEEN '2014-01-01' AND '2020-12-31'
      AND LEFT("GEO_ID",4) = 'zip/'
),
growth AS (
    /* attach previous-year population to compute the annual growth rate */
    SELECT
        p."GEO_ID",
        p.yr,
        p.population,
        LAG(p.population) OVER (PARTITION BY p."GEO_ID" ORDER BY p.yr) AS prev_population
    FROM pop p
),
growth_rate AS (
    /* growth rate for 2015-2020; keep ZIPs with ≥25k population that year */
    SELECT
        g."GEO_ID",
        g.yr                                             AS year,
        g.population,
        ( (g.population - g.prev_population) * 100.0 / g.prev_population ) AS growth_pct
    FROM growth g
    WHERE g.yr BETWEEN 2015 AND 2020
      AND g.prev_population IS NOT NULL
      AND g.population >= 25000
),
state_map AS (
    /* map ZIP GEO_IDs to state abbreviations */
    SELECT
        gr."GEO_ID"                                      AS zip_geo_id,
        SUBSTR(gi."ISO_3166_2_CODE",4,2)                 AS state_abbr
    FROM GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_RELATIONSHIPS gr
    JOIN GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_INDEX gi
          ON gi."GEO_ID" = gr."RELATED_GEO_ID"
    WHERE gr."RELATED_LEVEL"      = 'State'
      AND gr."RELATIONSHIP_TYPE" IN ('Contains','Overlaps')
      AND gr."GEO_ID" LIKE 'zip/%'
),
ranked AS (
    /* rank ZIPs by growth rate within each year */
    SELECT
        gr.year,
        SUBSTR(gr."GEO_ID",5)         AS zip_code,
        sm.state_abbr,
        ROUND(gr.growth_pct,4)        AS growth_pct,
        ROW_NUMBER() OVER (PARTITION BY gr.year ORDER BY gr.growth_pct DESC) AS rn
    FROM growth_rate gr
    LEFT JOIN state_map sm
           ON gr."GEO_ID" = sm.zip_geo_id
)
SELECT
    year,
    zip_code,
    state_abbr,
    growth_pct
FROM ranked
WHERE rn = 2                                   -- second-highest growth rate
ORDER BY year;