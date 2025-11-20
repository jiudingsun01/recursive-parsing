WITH filtered_transfers AS (
    SELECT
        TO_TIMESTAMP("block_timestamp" / 1000000)                        AS ts,
        TRY_TO_NUMBER("value")                                           AS val
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") = '0x68e54af74b22acaccffa04ccaad13be16ed14eac'
      AND (
            LOWER("from_address") = '0x8babf0ba311aab914c00e8fda7e8558a8b66de5d'
         OR LOWER("to_address")  = '0xfbd6c6b112214d949dcdfb1217153bc0a742862f'
      )
      -- Between 2019-01-01 00:00:00 and 2020-12-31 23:59:59 UTC (micro-seconds)
      AND "block_timestamp" >= 1546300800000000      -- 2019-01-01 00:00:00
      AND "block_timestamp" < 1609459200000000       -- 2021-01-01 00:00:00 (exclusive)
), hourly_sums AS (
    SELECT
        DATE_TRUNC('HOUR', ts)                AS hour_ts,
        SUM(val)                              AS hourly_value
    FROM filtered_transfers
    GROUP BY 1
), hourly_changes AS (
    SELECT
        hour_ts,
        YEAR(hour_ts)                         AS yr,
        hourly_value,
        hourly_value
          - LAG(hourly_value) OVER (PARTITION BY YEAR(hour_ts) ORDER BY hour_ts)
                                              AS hourly_change
    FROM hourly_sums
), avg_hourly_changes AS (
    SELECT
        yr,
        AVG(hourly_change)                    AS avg_hourly_change
    FROM hourly_changes
    WHERE hourly_change IS NOT NULL
    GROUP BY yr
), yearly_avgs AS (
    SELECT
        MAX(CASE WHEN yr = 2019 THEN avg_hourly_change END) AS avg_2019,
        MAX(CASE WHEN yr = 2020 THEN avg_hourly_change END) AS avg_2020
    FROM avg_hourly_changes
)
SELECT
    ROUND(avg_2020 - avg_2019, 4) AS "difference_avg_hourly_change"
FROM yearly_avgs;