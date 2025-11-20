/* ===============================================================
   Top 10 States – Vulnerable Population (2017 ACS 5-Yr)
   and Median-Income Change 2015→2018 (ZIP-code based)
================================================================*/
WITH
/* -----------------------------------------------------------
1. 2017 State-level Vulnerable-Population Score
------------------------------------------------------------*/
state_vulnerability AS (
    SELECT
        sf."state"                                                AS "state_name",
        (
              0.38423645320197042 * COALESCE(st."employed_wholesale_trade", 0)
            + 0.48071410777129553 * COALESCE(st."occupation_natural_resources_construction_maintenance", 0)
            + 0.89455676291236841 * COALESCE(st."employed_arts_entertainment_recreation_accommodation_food", 0)
            + 0.31315240083507306 * COALESCE(st."employed_information", 0)
            + 0.51000000000000000 * COALESCE(st."employed_retail_trade", 0)
            + 0.03929929839422874 * COALESCE(st."employed_public_administration", 0)
            + 0.36555534476489654 * COALESCE(st."occupation_services", 0)
            + 0.20323178400562944 * COALESCE(st."employed_education_health_social", 0)
            + 0.36805065936180870 * COALESCE(st."employed_transportation_warehousing_utilities", 0)
            + 0.40618955512572535 * COALESCE(st."employed_manufacturing", 0)
        )                                                         AS "vulnerable_population"
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.STATE_2017_5YR            st
    JOIN CENSUS_BUREAU_ACS_2.CYCLISTIC.STATE_FIPS                        sf
      ON LPAD(sf."fips"::STRING, 2, '0') = st."geo_id"
),

/* -----------------------------------------------------------
2. Average ZIP-code Median Income, 2015
------------------------------------------------------------*/
zip_income_2015 AS (
    SELECT
        b."state_name"                                           AS "state_name",
        AVG(mi)                                                  AS "avg_income_2015"
    FROM (
        SELECT
            z."geo_id",
            TRY_TO_NUMBER(z."median_income"::STRING) AS mi
        FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2015_5YR z
    ) z
    JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES.ZIP_CODES b
      ON b."zip_code" = z."geo_id"
    WHERE mi IS NOT NULL
      AND mi <> -666666666
    GROUP BY b."state_name"
),

/* -----------------------------------------------------------
3. Average ZIP-code Median Income, 2018
------------------------------------------------------------*/
zip_income_2018_clean AS (
    SELECT
        zi."geo_id",
        AVG(
            CASE
                WHEN zi."median_income" IS NULL OR zi."median_income" = -666666666
                THEN NULL
                ELSE zi."median_income"
            END
        ) AS median_income_clean
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.ZIP_CODES_2018_5YR zi
    GROUP BY zi."geo_id"
),
zip_income_2018 AS (
    SELECT
        b."state_name"                                  AS "state_name",
        AVG(c.median_income_clean)                      AS "avg_income_2018"
    FROM zip_income_2018_clean c
    JOIN CENSUS_BUREAU_ACS_2.GEO_US_BOUNDARIES.ZIP_CODES b
      ON b."zip_code" = c."geo_id"
    WHERE c.median_income_clean IS NOT NULL
    GROUP BY b."state_name"
),

/* -----------------------------------------------------------
4. State-level Median-Income Change, 2015 → 2018
------------------------------------------------------------*/
state_income_change AS (
    SELECT
        i15."state_name",
        i15."avg_income_2015",
        i18."avg_income_2018",
        (i18."avg_income_2018" - i15."avg_income_2015") AS "median_income_change"
    FROM zip_income_2015 i15
    JOIN zip_income_2018 i18
      ON i15."state_name" = i18."state_name"
)

/* -----------------------------------------------------------
5. Combine & Select Top 10 States
------------------------------------------------------------*/
SELECT
    sv."state_name"                                         AS "State",
    ROUND(sv."vulnerable_population", 2)                    AS "Vulnerable_Population_Score",
    ROUND(ic."median_income_change", 2)                     AS "Median_Income_Change_2015_2018"
FROM state_vulnerability sv
JOIN state_income_change ic
  ON sv."state_name" = ic."state_name"
ORDER BY sv."vulnerable_population" DESC
LIMIT 10;