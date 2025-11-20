WITH tract_2017 AS (   -- 2017 tract-level data with adjusted non-labor-force calculation
    SELECT
        "geo_id",
        SUBSTR("geo_id", 1, 2)                               AS state_fips,
        GREATEST(
            0,
            COALESCE("unemployed_pop", 0)
          + COALESCE("not_in_labor_force", 0)
          - COALESCE("group_quarters", 0)
        )                                                    AS adj_nlf,
        COALESCE("total_pop", 0)                             AS total_pop
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2017_5YR"
),
income_delta AS (        -- join 2015 & 2018 median incomes to compute change
    SELECT
        t."geo_id",
        t.state_fips,
        t.adj_nlf,
        t.total_pop,
        ci2018."median_income"  - ci2015."median_income"     AS income_change
    FROM tract_2017                AS t
    LEFT JOIN CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2015_5YR"  ci2015
           ON t."geo_id" = ci2015."geo_id"
    LEFT JOIN CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2018_5YR"  ci2018
           ON t."geo_id" = ci2018."geo_id"
    WHERE ci2015."median_income" IS NOT NULL
      AND ci2018."median_income" IS NOT NULL
),
state_rollup AS (        -- aggregate by state
    SELECT
        state_fips,
        SUM(income_change)                                   AS total_median_income_change,
        SUM(adj_nlf)                                         AS total_adjusted_non_labor_force,
        AVG(
            CASE 
                WHEN total_pop > 0 THEN adj_nlf / total_pop 
                ELSE NULL 
            END
        )                                                    AS avg_population_adjusted_proportion
    FROM income_delta
    GROUP BY state_fips
),
with_states AS (         -- attach state abbreviations
    SELECT
        gb."state"                                           AS state_abbr,
        sr.total_median_income_change,
        sr.total_adjusted_non_labor_force,
        sr.avg_population_adjusted_proportion
    FROM state_rollup sr
    JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."STATES" gb
      ON gb."state_fips_code" = sr.state_fips
)
SELECT
    state_abbr,
    ROUND(total_median_income_change, 4)         AS "total_median_income_change",
    ROUND(total_adjusted_non_labor_force, 4)     AS "total_adjusted_non_labor_force",
    ROUND(avg_population_adjusted_proportion,4)  AS "avg_population_adjusted_proportion"
FROM with_states
ORDER BY total_adjusted_non_labor_force ASC
LIMIT 3;