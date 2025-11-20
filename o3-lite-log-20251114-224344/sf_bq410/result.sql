WITH
/* ---------- 2017 tract–level adjusted non-labor force and proportion ---------- */
tract_2017 AS (
    SELECT
        "geo_id",
        "total_pop",
        /* adjusted non–labor force population, clamped at 0 */
        GREATEST(
            0 ,
            COALESCE("unemployed_pop",0) 
          + COALESCE("not_in_labor_force",0) 
          - COALESCE("group_quarters",0)
        )                                                       AS adj_nlf,
        /* tract–level proportion */
        CASE 
            WHEN "total_pop" IS NOT NULL AND "total_pop" <> 0 
            THEN  GREATEST(
                    0 ,
                    COALESCE("unemployed_pop",0) 
                  + COALESCE("not_in_labor_force",0) 
                  - COALESCE("group_quarters",0)
                 ) / "total_pop"
        END                                                     AS tract_prop,
        SUBSTR("geo_id",1,2)                                    AS state_fips
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2017_5YR"
),

/* ---------- 2015 and 2018 tract median incomes ---------- */
tract_2015 AS (
    SELECT "geo_id", "median_income" AS med_2015
    FROM   CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2015_5YR"
),
tract_2018 AS (
    SELECT "geo_id", "median_income" AS med_2018
    FROM   CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2018_5YR"
),

/* ---------- Median-income change (2018 – 2015) per tract ---------- */
income_diff AS (
    SELECT
        p."geo_id",
        (e.med_2018 - p.med_2015)   AS med_inc_diff
    FROM tract_2015  p
    JOIN tract_2018  e  ON e."geo_id" = p."geo_id"
    WHERE p.med_2015 IS NOT NULL 
      AND e.med_2018 IS NOT NULL
)

/* ---------- Combine 2017 tract data with income differences ---------- */
SELECT
    s."state"                                             AS state_abbrev,
    ROUND( SUM(d.med_inc_diff)                , 4)        AS total_median_income_change,
    ROUND( SUM(t.adj_nlf)                     , 4)        AS total_adjusted_non_labor_force,
    ROUND( AVG(t.tract_prop)                  , 4)        AS avg_population_adjusted_proportion
FROM        tract_2017        t
INNER JOIN  income_diff       d  ON d."geo_id" = t."geo_id"
INNER JOIN  CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."STATES"  s
            ON s."state_fips_code" = t.state_fips
GROUP BY s."state"
ORDER BY total_adjusted_non_labor_force ASC
LIMIT 3;