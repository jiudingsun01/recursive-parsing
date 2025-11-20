WITH state_emp AS (
    SELECT
        CAST("geo_id" AS NUMBER)              AS fips,
        "employed_wholesale_trade"            AS wholesale_emp_2017,
        "employed_manufacturing"              AS manufacturing_emp_2017
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.STATE_2017_1YR
), vulnerable_calc AS (
    SELECT
        sf."state"                                                                                 AS state_name,
        ROUND(se.wholesale_emp_2017 * 0.38, 4)                                                     AS vulnerable_wholesale_trade_workers,
        ROUND(se.manufacturing_emp_2017 * 0.41, 4)                                                 AS vulnerable_manufacturing_workers,
        ROUND(se.wholesale_emp_2017 * 0.38 + se.manufacturing_emp_2017 * 0.41, 4)                  AS total_vulnerable_workers
    FROM state_emp se
    JOIN CENSUS_BUREAU_ACS_2.CYCLISTIC.STATE_FIPS sf
          ON se.fips = sf."fips"
)
SELECT
    state_name,
    vulnerable_wholesale_trade_workers,
    vulnerable_manufacturing_workers,
    total_vulnerable_workers
FROM vulnerable_calc
ORDER BY total_vulnerable_workers DESC;