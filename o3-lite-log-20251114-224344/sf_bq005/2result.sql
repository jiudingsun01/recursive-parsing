WITH ordered_blocks AS (
    SELECT
        "number"                                                    AS "block_number",
        "timestamp"                                                 AS "block_ts_us",
        TO_DATE(TO_TIMESTAMP_LTZ("timestamp", 6))                   AS "block_date",
        LAG("timestamp") OVER (ORDER BY "number")                   AS "prev_block_ts_us"
    FROM
        CRYPTO.CRYPTO_BITCOIN.BLOCKS
),
intervals_2023 AS (
    SELECT
        "block_date",
        ("block_ts_us" - "prev_block_ts_us") / 1000000.0            AS "interval_seconds"
    FROM
        ordered_blocks
    WHERE
        "prev_block_ts_us" IS NOT NULL                      -- exclude genesis block
        AND "block_date" BETWEEN '2023-01-01' AND '2023-12-31'
)
SELECT
    "block_date"                              AS "date",
    ROUND(AVG("interval_seconds"), 4)         AS "avg_block_interval_seconds"
FROM
    intervals_2023
GROUP BY
    "block_date"
ORDER BY
    "block_date"
LIMIT 10;