WITH tract_metrics AS (
    /* 1. 2017 tract-level adjusted non-labor-force metrics */
    SELECT
        t17."geo_id"                                                         AS GEO_ID,
        SUBSTR(t17."geo_id", 1, 2)                                           AS STATE_FIPS,
        /* adjusted non-labor-force population (clamped at zero) */
        GREATEST(
            0,
            COALESCE(t17."unemployed_pop", 0)
          + COALESCE(t17."not_in_labor_force", 0)
          - COALESCE(t17."group_quarters", 0)
        )                                                                    AS ADJUSTED_NLF,
        t17."total_pop"                                                      AS TOTAL_POP,
        CASE
            WHEN t17."total_pop" > 0 THEN
                 GREATEST(
                     0,
                     COALESCE(t17."unemployed_pop", 0)
                   + COALESCE(t17."not_in_labor_force", 0)
                   - COALESCE(t17."group_quarters", 0)
                 ) / t17."total_pop"
        END                                                                  AS ADJ_PROP
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2017_5YR" AS t17
), income_change AS (
    /* 2. Median-income change between 2015 and 2018 per tract */
    SELECT
        t18."geo_id"                                                         AS GEO_ID,
        (t18."median_income" - t15."median_income")                          AS INC_DIFF
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2018_5YR" AS t18
    JOIN CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2015_5YR" AS t15
      ON t18."geo_id" = t15."geo_id"
    WHERE t18."median_income" IS NOT NULL
      AND t15."median_income" IS NOT NULL
), combined AS (
    /* 3. Merge metrics with income change */
    SELECT
        tm.STATE_FIPS,
        tm.ADJUSTED_NLF,
        tm.TOTAL_POP,
        tm.ADJ_PROP,
        ic.INC_DIFF
    FROM tract_metrics tm
    JOIN income_change ic
      ON tm.GEO_ID = ic.GEO_ID
)
SELECT
    s."state"                                            AS STATE_ABBREVIATION,
    ROUND(SUM(c.INC_DIFF), 4)                            AS TOTAL_MEDIAN_INCOME_CHANGE,
    ROUND(SUM(c.ADJUSTED_NLF), 4)                        AS TOTAL_ADJUSTED_NON_LABOR_FORCE,
    ROUND(AVG(c.ADJ_PROP), 4)                            AS AVG_POPULATION_ADJUSTED_PROPORTION
FROM combined c
JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."STATES" AS s
  ON c.STATE_FIPS = s."state_fips_code"
GROUP BY s."state"
ORDER BY TOTAL_ADJUSTED_NON_LABOR_FORCE ASC
LIMIT 3;