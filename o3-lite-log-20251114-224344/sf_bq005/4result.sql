WITH ordered_blocks AS (
    /* Give every Bitcoin block an increasing row number ordered by block height.
       Keep the original micro-second Unix timestamp.                               */
    SELECT
        "number"                            AS block_number,
        "timestamp"                         AS ts_micro,
        ROW_NUMBER() OVER (ORDER BY "number") AS rn
    FROM CRYPTO.CRYPTO_BITCOIN.BLOCKS
),
consecutive_pairs AS (
    /* Self-join adjacent (current & previous) blocks via the row number.
       This automatically drops the genesis block because it has no predecessor.   */
    SELECT
        cur.block_number     AS curr_block,
        cur.ts_micro         AS curr_ts,
        prev.block_number    AS prev_block,
        prev.ts_micro        AS prev_ts
    FROM ordered_blocks cur
    JOIN ordered_blocks prev
          ON cur.rn = prev.rn + 1          -- previous (immediately smaller) row
),
intervals_2023 AS (
    /* Keep only those intervals whose LATER block was mined in 2023.
       Convert micro-seconds to seconds for the interval length.                    */
    SELECT
        TO_DATE(TO_TIMESTAMP_LTZ(curr_ts, 6))               AS block_date,
        (curr_ts - prev_ts) / 1000000.0                     AS interval_seconds
    FROM consecutive_pairs
    WHERE curr_ts >= 1672531200000000        -- 2023-01-01 00:00:00 UTC (µs)
      AND curr_ts < 1704067200000000         -- 2024-01-01 00:00:00 UTC (µs)
)
SELECT
    block_date,
    ROUND(AVG(interval_seconds), 4) AS avg_interval_seconds
FROM intervals_2023
GROUP BY block_date
ORDER BY block_date
LIMIT 10;