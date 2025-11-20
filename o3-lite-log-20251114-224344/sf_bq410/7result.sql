WITH tract_2017 AS (
    SELECT
        "geo_id",
        COALESCE("unemployed_pop", 0)           AS unemployed_pop,
        COALESCE("not_in_labor_force", 0)       AS not_in_labor_force,
        COALESCE("group_quarters", 0)           AS group_quarters,
        "total_pop"
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.CENSUSTRACT_2017_5YR
),
adj_2017 AS (
    SELECT
        SUBSTR("geo_id", 1, 2)                                    AS state_fips,
        GREATEST(
            0,
            unemployed_pop + not_in_labor_force - group_quarters
        )                                                         AS adjusted_nlf,
        CASE
            WHEN "total_pop" > 0 THEN
                GREATEST(
                    0,
                    unemployed_pop + not_in_labor_force - group_quarters
                ) / "total_pop"
        END                                                       AS proportion
    FROM tract_2017
),
state_adj AS (
    SELECT
        state_fips,
        SUM(adjusted_nlf)                 AS total_adjusted_nlf,
        AVG(proportion)                   AS avg_adjusted_proportion
    FROM adj_2017
    GROUP BY state_fips
),
income_diff AS (
    SELECT
        t15."geo_id",
        (t18."median_income" - t15."median_income") AS income_change
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.CENSUSTRACT_2015_5YR AS t15
    INNER JOIN CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.CENSUSTRACT_2018_5YR AS t18
        ON t15."geo_id" = t18."geo_id"
    WHERE t15."median_income" IS NOT NULL
      AND t18."median_income" IS NOT NULL
),
state_income_change AS (
    SELECT
        SUBSTR("geo_id", 1, 2) AS state_fips,
        SUM(income_change)     AS total_income_change
    FROM income_diff
    GROUP BY state_fips
),
combined AS (
    SELECT
        st."state_fips_code"                 AS state_fips,
        st."state"                           AS state_abbrev,
        sa.total_adjusted_nlf,
        sic.total_income_change,
        sa.avg_adjusted_proportion
    FROM state_adj               AS sa
    JOIN state_income_change     AS sic
         ON sa.state_fips = sic.state_fips
    JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES.STATES AS st
         ON st."state_fips_code" = sa.state_fips
)
SELECT
    state_abbrev,
    total_income_change AS total_median_income_change,
    total_adjusted_nlf,
    avg_adjusted_proportion
FROM combined
ORDER BY total_adjusted_nlf ASC
LIMIT 3;