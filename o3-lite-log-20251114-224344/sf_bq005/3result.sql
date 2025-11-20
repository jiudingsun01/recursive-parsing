/* Daily average Bitcoin block interval (in seconds) for 2023 */
WITH ordered_blocks AS (
    SELECT
        "number"                                              AS "block_number",
        "timestamp"                                           AS "block_timestamp",
        LEAD("timestamp") OVER (ORDER BY "number")            AS "next_block_timestamp"
    FROM CRYPTO.CRYPTO_BITCOIN.BLOCKS
),
intervals AS (
    SELECT
        CAST(TO_TIMESTAMP("block_timestamp" / 1000000) AS DATE)                     AS "block_date",
        ("next_block_timestamp" - "block_timestamp") / 1000000.0                   AS "interval_seconds"
    FROM ordered_blocks
    WHERE "next_block_timestamp" IS NOT NULL          -- exclude the last (tip) block
)
SELECT
    "block_date",
    ROUND(AVG("interval_seconds"), 4) AS "avg_interval_seconds"
FROM intervals
WHERE "block_date" BETWEEN '2023-01-01' AND '2023-12-31'
GROUP BY "block_date"
ORDER BY "block_date"
LIMIT 10;