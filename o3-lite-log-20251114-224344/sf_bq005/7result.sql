WITH ordered AS (
    /* Get each block together with the previous block’s timestamp */
    SELECT
        "number"               AS "block_number",
        "timestamp"            AS "ts",
        LAG("timestamp") OVER (ORDER BY "number") AS "prev_ts"
    FROM CRYPTO.CRYPTO_BITCOIN.BLOCKS
    WHERE "timestamp" IS NOT NULL
),
intervals AS (
    /* Calculate the interval (in seconds) between consecutive blocks
       and attach it to the date of the later block */
    SELECT
        TO_DATE(TO_TIMESTAMP("ts" / 1000000.0))           AS "block_date",
        ("ts" - "prev_ts") / 1000000.0                    AS "interval_seconds"
    FROM ordered
    WHERE "prev_ts" IS NOT NULL          -- Excludes the genesis block
)
SELECT
    "block_date",
    ROUND(AVG("interval_seconds"), 4)    AS "avg_interval_seconds"
FROM intervals
WHERE "block_date" BETWEEN '2023-01-01' AND '2023-12-31'
GROUP BY "block_date"
ORDER BY "block_date"
LIMIT 10;