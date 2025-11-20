WITH ordered_blocks AS (
    -- give each block (except genesis) a sequential row number
    SELECT 
        ROW_NUMBER() OVER (ORDER BY "number")             AS rn,
        "number",
        "timestamp"
    FROM CRYPTO.CRYPTO_BITCOIN.BLOCKS
    WHERE "number" > 0          -- exclude the genesis block
), intervals AS (
    -- self-join consecutive rows (rn with rn+1) to obtain every block-to-block interval
    SELECT
        curr."number"                               AS curr_block_number,
        curr."timestamp"                            AS curr_ts,
        prev."timestamp"                            AS prev_ts,
        (curr."timestamp" - prev."timestamp")/1000000.0  AS interval_seconds   -- microseconds → seconds
    FROM ordered_blocks  curr
    JOIN ordered_blocks  prev
          ON  curr.rn = prev.rn + 1
)
-- aggregate by calendar day (UTC) of the “current” block’s timestamp
SELECT
    TO_DATE( TO_TIMESTAMP_LTZ( curr_ts / 1000000 ) )           AS block_date,
    AVG(interval_seconds)                                      AS avg_block_interval_seconds
FROM intervals
WHERE block_date BETWEEN '2023-01-01' AND '2023-12-31'         -- keep only 2023 days
GROUP BY block_date
ORDER BY block_date
LIMIT 10;