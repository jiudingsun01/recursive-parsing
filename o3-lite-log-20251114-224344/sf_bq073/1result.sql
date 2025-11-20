/*--------------------------------------------------------------------
Using the 2017 ACS state–level employment counts we:
  1. Calculate “vulnerable” workers as:
       • 38 % of wholesale-trade employment
       • 41 % of manufacturing employment
  2. Join state FIPS codes to their names
  3. Return each state’s vulnerable‐worker totals, ordered descending
--------------------------------------------------------------------*/
WITH state_emp_2017 AS (
    SELECT
        CAST("geo_id" AS NUMBER)        AS fips,
        "employed_wholesale_trade"      AS wholesale_emp,
        "employed_manufacturing"        AS manufacturing_emp
    FROM CENSUS_BUREAU_ACS_2.CENSUS_BUREAU_ACS.STATE_2017_1YR
),

vulnerable_calc AS (
    SELECT
        fips,
        wholesale_emp * 0.38            AS vulnerable_wholesale,
        manufacturing_emp * 0.41        AS vulnerable_manufacturing
    FROM state_emp_2017
),

state_names AS (
    SELECT
        CAST("fips" AS NUMBER)          AS fips,
        "state"                         AS state_name
    FROM CENSUS_BUREAU_ACS_2.CYCLISTIC.STATE_FIPS
)

SELECT
    sn.state_name                                                  AS "STATE",
    ROUND(SUM(vc.vulnerable_wholesale),       4)                   AS "VULNERABLE_WHOLESALE_WORKERS",
    ROUND(SUM(vc.vulnerable_manufacturing),   4)                   AS "VULNERABLE_MANUFACTURING_WORKERS",
    ROUND(SUM(vc.vulnerable_wholesale + 
              vc.vulnerable_manufacturing),   4)                   AS "TOTAL_VULNERABLE_WORKERS"
FROM   vulnerable_calc vc
JOIN   state_names     sn  ON sn.fips = vc.fips
GROUP  BY sn.state_name
ORDER  BY "TOTAL_VULNERABLE_WORKERS" DESC;