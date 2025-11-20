WITH ordered_blocks AS (
    -- 1.  Order all Bitcoin blocks by height and grab the previous block’s timestamp
    SELECT
        "number"                                                   AS block_number ,
        "timestamp"                                                AS ts_us ,          -- micro-seconds since epoch
        LAG("timestamp") OVER (ORDER BY "number")                  AS prev_ts_us       -- previous block’s ts
    FROM CRYPTO.CRYPTO_BITCOIN.BLOCKS
),

intervals AS (
    -- 2.  Keep rows that have a predecessor (exclude the genesis block)
    --     and turn the current block’s timestamp into its calendar date
    SELECT
        TO_DATE(TO_TIMESTAMP(ts_us / 1000000))                     AS block_date ,     -- YYYY-MM-DD (UTC)
        (ts_us - prev_ts_us) / 1000000.0                           AS interval_seconds -- micro->seconds
    FROM ordered_blocks
    WHERE prev_ts_us IS NOT NULL
)

-- 3.  Compute the (unadjusted) average interval per calendar day for 2023
SELECT
    block_date ,
    ROUND(AVG(interval_seconds), 4)                                AS avg_block_interval_seconds
FROM intervals
WHERE block_date BETWEEN '2023-01-01' AND '2023-12-31'
GROUP BY block_date
ORDER BY block_date
LIMIT 10;