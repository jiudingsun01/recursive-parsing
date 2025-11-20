WITH

/* ---- 1.  2017 tract-level adjusted non-labor-force stats ---- */
tract17 AS (
    SELECT
        SUBSTR("geo_id",1,2)                                          AS state_fips ,
        GREATEST(
            COALESCE("unemployed_pop",0)
          + COALESCE("not_in_labor_force",0)
          - COALESCE("group_quarters",0)
        ,0)                                                           AS adjusted_nlf ,
        "total_pop"                                                   AS total_pop
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2017_5YR"
),

state_nlf AS (
    SELECT
        state_fips ,
        SUM(adjusted_nlf)                                             AS total_adjusted_nlf ,
        AVG( CASE WHEN total_pop > 0 
                  THEN adjusted_nlf / total_pop 
             END )                                                    AS avg_adj_nlf_prop
    FROM tract17
    GROUP BY state_fips
),

/* ---- 2.  Median-income change per tract (2018 – 2015) ---- */
income_diff AS (
    SELECT
        SUBSTR(t15."geo_id",1,2)                                      AS state_fips ,
        (t18."median_income" - t15."median_income")                   AS income_change
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2015_5YR" t15
    JOIN CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS."CENSUSTRACT_2018_5YR" t18
          ON t15."geo_id" = t18."geo_id"
    WHERE t15."median_income" IS NOT NULL 
      AND t18."median_income" IS NOT NULL
),

state_income AS (
    SELECT
        state_fips ,
        SUM(income_change)                                            AS total_income_change
    FROM income_diff
    GROUP BY state_fips
),

/* ---- 3.  Map state FIPS to postal abbreviation ---- */
state_xwalk AS (
    SELECT
        "state_fips_code"                                             AS state_fips ,
        "state"                                                       AS state_abbrev
    FROM CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES."STATES"
)

/* ---- 4.  Combine, rank, and fetch top 3 states ---- */
SELECT
    sx.state_abbrev                                  AS "state_abbrev" ,
    si.total_income_change                           AS "total_median_income_change_2015_2018" ,
    sn.total_adjusted_nlf                            AS "total_adjusted_non_labor_force_pop" ,
    ROUND(sn.avg_adj_nlf_prop, 6)                    AS "avg_population_adjusted_proportion"
FROM state_nlf sn
JOIN state_income si   ON sn.state_fips = si.state_fips
JOIN state_xwalk  sx   ON sn.state_fips = sx.state_fips
ORDER BY sn.total_adjusted_nlf ASC
LIMIT 3;