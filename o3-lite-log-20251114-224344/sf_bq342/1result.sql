/* Average hourly change in token transfer values for the specified addresses
   – difference between 2020 and 2019                                      */

WITH transfers AS (
    SELECT
        DATE_TRUNC('hour', TO_TIMESTAMP("block_timestamp" / 1000000))  AS hour_ts,
        TRY_TO_DECIMAL("value")                                         AS val
    FROM   CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE  "token_address" = '0x68e54af74b22acaccffa04ccaad13be16ed14eac'
      AND ( "from_address" = '0x8babf0ba311aab914c00e8fda7e8558a8b66de5d'
         OR "to_address" = '0xfbd6c6b112214d949dcdfb1217153bc0a742862f')
      AND  TO_TIMESTAMP("block_timestamp" / 1000000) >= '2019-01-01'
      AND  TO_TIMESTAMP("block_timestamp" / 1000000) <  '2021-01-01'
),
hourly AS (
    /* total transferred per hour */
    SELECT
        hour_ts,
        SUM(val) AS hourly_value
    FROM   transfers
    GROUP  BY hour_ts
),
changes AS (
    /* difference to previous hour that had activity */
    SELECT
        hour_ts,
        hourly_value,
        hourly_value
          - LAG(hourly_value) OVER (ORDER BY hour_ts) AS change,
        YEAR(hour_ts)                                  AS yr
    FROM   hourly
),
avg_changes AS (
    SELECT
        yr,
        AVG(change) AS avg_change
    FROM   changes
    WHERE  change IS NOT NULL        -- exclude first hour in each series
    GROUP  BY yr
)
SELECT
    ROUND(
        MAX(CASE WHEN yr = 2020 THEN avg_change END) -
        MAX(CASE WHEN yr = 2019 THEN avg_change END)
    , 4) AS "AVG_HOURLY_CHANGE_DIFFERENCE_2020_MINUS_2019"
FROM   avg_changes;