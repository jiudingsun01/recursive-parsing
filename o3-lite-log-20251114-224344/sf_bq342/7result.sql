WITH base AS (
    SELECT
        TO_TIMESTAMP("block_timestamp" / 1000000)              AS ts,
        TRY_TO_DECIMAL("value")                                AS token_value
    FROM
        CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE
        LOWER("token_address") = '0x68e54af74b22acaccffa04ccaad13be16ed14eac'
        AND (
               LOWER("from_address") = '0x8babf0ba311aab914c00e8fda7e8558a8b66de5d'
            OR LOWER("to_address")   = '0xfbd6c6b112214d949dcdfb1217153bc0a742862f'
        )
        -- micro-seconds range: 2019-01-01 00:00:00 UTC  ≤  ts  <  2021-01-01 00:00:00 UTC
        AND "block_timestamp" >= 1546300800000000
        AND "block_timestamp" <  1609459200000000
),
hourly_totals AS (
    SELECT
        DATE_TRUNC('hour', ts)           AS hour_ts,
        SUM(token_value)                 AS hour_value
    FROM base
    GROUP BY 1
),
hourly_changes AS (
    SELECT
        hour_ts,
        ABS(hour_value 
            - COALESCE(LAG(hour_value) OVER (ORDER BY hour_ts), 0)) AS hour_change
    FROM hourly_totals
),
yearly_avg_change AS (
    SELECT
        EXTRACT(year FROM hour_ts)               AS yr,
        AVG(hour_change)                         AS avg_hourly_change
    FROM hourly_changes
    GROUP BY 1
),
diff AS (
    SELECT
        COALESCE(MAX(CASE WHEN yr = 2020 THEN avg_hourly_change END), 0)
      - COALESCE(MAX(CASE WHEN yr = 2019 THEN avg_hourly_change END), 0)
        AS difference_avg_hourly_change
    FROM yearly_avg_change
)
SELECT
    ROUND(difference_avg_hourly_change, 4) AS "difference_avg_hourly_change"
FROM diff;