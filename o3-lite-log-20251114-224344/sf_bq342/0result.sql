/* 1.  Filter all ERC-20 transfers of the token
        0x68e54af74b22acaccffa04ccaad13be16ed14eac
   2.  Keep only those where
        – sender = 0x8babf0ba311aab914c00e8fda7e8558a8b66de5d  OR
        – receiver = 0xfbd6c6b112214d949dcdfb1217153bc0a742862f
   3.  Restrict to the period 2019-01-01 … 2020-12-31
   4.  Aggregate per hour → total token amount transferred each hour
   5.  Compute the average of those hourly totals for 2019 and for 2020
   6.  Return both yearly averages and their difference (2020 – 2019)
*/
WITH filtered AS (
    SELECT
        TO_TIMESTAMP_LTZ("block_timestamp" / 1000000)                                  AS ts,
        TO_DECIMAL("value")                                                             AS val
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE LOWER("token_address")  = '0x68e54af74b22acaccffa04ccaad13be16ed14eac'
      AND (
           LOWER("from_address") = '0x8babf0ba311aab914c00e8fda7e8558a8b66de5d'
           OR
           LOWER("to_address")   = '0xfbd6c6b112214d949dcdfb1217153bc0a742862f'
      )
),
period AS (
    SELECT *
    FROM filtered
    WHERE ts BETWEEN '2019-01-01 00:00:00'::TIMESTAMP_LTZ
                 AND '2020-12-31 23:59:59'::TIMESTAMP_LTZ
),
hourly AS (
    SELECT
        DATE_TRUNC('HOUR', ts)                  AS hour_ts,
        SUM(val)                                AS hour_total
    FROM period
    GROUP BY hour_ts
),
yearly_avg AS (
    SELECT
        EXTRACT(YEAR FROM hour_ts)              AS yr,
        AVG(hour_total)                         AS avg_hourly_total
    FROM hourly
    GROUP BY yr
    HAVING yr IN (2019, 2020)
)
SELECT
    COALESCE(MAX(CASE WHEN yr = 2019 THEN avg_hourly_total END), 0) AS "AVG_HOURLY_VALUE_2019",
    COALESCE(MAX(CASE WHEN yr = 2020 THEN avg_hourly_total END), 0) AS "AVG_HOURLY_VALUE_2020",
    COALESCE(MAX(CASE WHEN yr = 2020 THEN avg_hourly_total END), 0)
      - COALESCE(MAX(CASE WHEN yr = 2019 THEN avg_hourly_total END), 0) AS "DIFFERENCE_2020_MINUS_2019"
FROM yearly_avg;