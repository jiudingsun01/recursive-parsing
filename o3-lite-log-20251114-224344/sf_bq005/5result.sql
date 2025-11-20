WITH ordered_blocks AS (
    SELECT
        "number",
        "timestamp",
        LAG("timestamp") OVER (ORDER BY "number")      AS prev_ts,
        LAG("number")    OVER (ORDER BY "number")      AS prev_num
    FROM CRYPTO.CRYPTO_BITCOIN.BLOCKS
),
block_intervals AS (
    -- keep only rows that have a predecessor (prev_ts) and where that predecessor is NOT the genesis block
    SELECT
        CAST(TO_TIMESTAMP_NTZ("timestamp" / 1000000) AS DATE)               AS block_date,     -- date of the CURRENT block
        ("timestamp" - prev_ts) / 1000000.0                                  AS interval_seconds
    FROM ordered_blocks
    WHERE prev_ts IS NOT NULL           -- must have a preceding block
      AND prev_num > 0                  -- exclude any interval that involves the genesis block (#0)
)
SELECT
    block_date,
    ROUND(AVG(interval_seconds), 4)     AS avg_block_interval_seconds
FROM block_intervals
WHERE block_date BETWEEN '2023-01-01' AND '2023-12-31'   -- restrict to calendar year 2023
GROUP BY block_date
ORDER BY block_date
LIMIT 10;