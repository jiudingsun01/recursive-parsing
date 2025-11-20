WITH pop AS (
    /* 5-Year ACS total population estimates for ZIP Code Tabulation Areas (ZCTAs).
       Variable: B01003_001E_5YR  = Total Population, 5-Year Estimate           */
    SELECT
        "GEO_ID",                       -- format: zip/NNNNN
        CAST("DATE" AS DATE)  AS obs_date,
        TO_NUMBER("VALUE")    AS population
    FROM GLOBAL_GOVERNMENT.CYBERSYN.AMERICAN_COMMUNITY_SURVEY_TIMESERIES
    WHERE "VARIABLE" = 'B01003_001E_5YR'
      AND "GEO_ID"  LIKE 'zip/%'
      AND YEAR("DATE") BETWEEN 2014 AND 2020         -- include prior year for growth calc
), pop_lag AS (
    /* attach previous-year population to compute annual growth */
    SELECT
        "GEO_ID",
        YEAR(obs_date)                                 AS yr,
        population,
        LAG(population) OVER (PARTITION BY "GEO_ID" ORDER BY obs_date) AS prev_pop
    FROM pop
), growth AS (
    SELECT
        "GEO_ID",
        yr                                             AS year,
        population,
        prev_pop,
        CASE 
            WHEN prev_pop > 0 THEN (population - prev_pop) / prev_pop * 100
        END                                            AS growth_pct
    FROM pop_lag
    WHERE yr BETWEEN 2015 AND 2020
), qualified AS (
    /* keep ZCTAs with ≥25,000 population and non-null growth */
    SELECT *
    FROM growth
    WHERE population >= 25000
      AND growth_pct IS NOT NULL
), ranked AS (
    /* rank by growth within each year */
    SELECT
        q.*,
        DENSE_RANK() OVER (PARTITION BY year ORDER BY growth_pct DESC) AS rk
    FROM qualified q
), zip_to_state AS (
    /* map each ZIP to its state using geography relationships */
    SELECT
        gr."RELATED_GEO_ID"  AS zip_geo_id,
        gi."ISO_3166_2_CODE" AS state_code
    FROM GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_RELATIONSHIPS gr
    JOIN GLOBAL_GOVERNMENT.CYBERSYN.GEOGRAPHY_INDEX gi
          ON gi."GEO_ID" = gr."GEO_ID"
    WHERE gr."RELATIONSHIP_TYPE" = 'Contains'
      AND gr."LEVEL"           = 'State'
      AND gr."RELATED_LEVEL"   = 'CensusZipCodeTabulationArea'
)
SELECT
    r.year,
    REGEXP_REPLACE(r."GEO_ID", 'zip/', '')                          AS zip_code,
    SUBSTR(z.state_code, 4)                                         AS state_abbreviation,
    ROUND(r.growth_pct, 4)                                          AS annual_growth_rate_percentage
FROM ranked r
LEFT JOIN zip_to_state z
       ON z.zip_geo_id = r."GEO_ID"
WHERE r.rk = 2
ORDER BY r.year;