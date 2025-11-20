WITH state_employment_2017 AS (          -- 2017 ACS employment by state
    SELECT
        CAST("geo_id" AS NUMBER)                           AS fips,
        "employed_wholesale_trade"                        AS wholesale_trade_emp,
        "employed_manufacturing"                          AS manufacturing_emp
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.STATE_2017_1YR
),
vulnerable_state AS (                -- apply “vulnerable” percentages
    SELECT
        fips,
        wholesale_trade_emp * 0.38   AS vulnerable_wholesale_trade,
        manufacturing_emp   * 0.41   AS vulnerable_manufacturing
    FROM state_employment_2017
)
SELECT
    sf."state"                                                     AS state_name,
    ROUND(SUM(vs.vulnerable_wholesale_trade),4)       AS vulnerable_wholesale_trade_workers,
    ROUND(SUM(vs.vulnerable_manufacturing),4)         AS vulnerable_manufacturing_workers,
    ROUND(SUM(vs.vulnerable_wholesale_trade + 
              vs.vulnerable_manufacturing),4)         AS total_vulnerable_workers
FROM vulnerable_state vs
JOIN CENSUS_BUREAU_ACS_2.CYCLISTIC.STATE_FIPS sf
      ON vs.fips = sf."fips"
GROUP BY sf."state"
ORDER BY total_vulnerable_workers DESC;