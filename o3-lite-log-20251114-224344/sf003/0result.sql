WITH population AS (  -- 5-Year ACS total-population estimates for ZIP (CZCTA)
    SELECT
        "GEO_ID",
        TRY_TO_DOUBLE("VALUE")                      AS population,     -- numeric population
        EXTRACT(YEAR FROM "DATE")                  AS yr
    FROM GLOBAL_GOVERNMENT.CYBERSYN.AMERICAN_COMMUNITY_SURVEY_TIMESERIES
    WHERE "GEO_ID" LIKE 'zip/%'                               -- ZIP Code Tabulation Areas
      AND "VARIABLE" LIKE 'B01003_001E_5YR%'                   -- Total population, 5-Year estimate
      AND "DATE" BETWEEN '2014-12-31' AND '2020-12-31'         -- keep years around window for growth calc
),
yearly_growth AS (      -- compute year-over-year growth
    SELECT
        c."GEO_ID",
        c.yr                                               AS year,
        p.population                                       AS pop_prev,
        c.population                                       AS pop_curr,
        ROUND( (c.population - p.population)
               / NULLIF(p.population,0) * 100 , 4)         AS growth_rate
    FROM population c
    JOIN population p
      ON c."GEO_ID" = p."GEO_ID"
     AND c.yr = p.yr + 1
),
with_states AS (        -- attach state GEO_ID; keep zips with ≥25k pop in year
    SELECT
        g.*,
        rel."RELATED_GEO_ID" AS state_geo_id
    FROM yearly_growth g
    JOIN GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_RELATIONSHIPS rel
      ON rel."GEO_ID" = g."GEO_ID"
     AND rel."RELATED_LEVEL" = 'State'
     AND rel."RELATIONSHIP_TYPE" IN ('Contains','Overlaps')
    WHERE g.pop_curr >= 25000
),
ranked AS (             -- rank growth within each year
    SELECT
        year,
        "GEO_ID",
        state_geo_id,
        growth_rate,
        ROW_NUMBER() OVER (PARTITION BY year ORDER BY growth_rate DESC) AS rn
    FROM with_states
)
SELECT
    r.year,
    SUBSTR(r."GEO_ID", 5)                                        AS "ZIP_CODE",
    SPLIT_PART(s."ISO_3166_2_CODE", '-', 2)                      AS "STATE_ABBREVIATION",
    r.growth_rate                                                AS "ANNUAL_GROWTH_RATE_PCT"
FROM ranked r
JOIN GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_INDEX s
  ON s."GEO_ID" = r.state_geo_id
WHERE r.rn = 2                   -- second-highest growth rate each year
  AND r.year BETWEEN 2015 AND 2020
ORDER BY r.year;