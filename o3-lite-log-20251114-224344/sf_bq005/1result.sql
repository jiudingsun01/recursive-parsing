WITH ordered_blocks AS (
    /* 1.  Assign a sequential row number to every Bitcoin block
          (ordered by the canonical block number) */
    SELECT
        "number"                                   AS block_number ,
        "timestamp"                                AS ts_micro      ,   -- micro-seconds since epoch
        TO_TIMESTAMP_NTZ("timestamp", 6)           AS ts            ,   -- convert to TIMESTAMP (µs precision)
        ROW_NUMBER() OVER (ORDER BY "number")      AS rn
    FROM
        CRYPTO.CRYPTO_BITCOIN.BLOCKS
),
consecutive_pairs AS (
    /* 2.  Self-join on the row number so each block is paired with its
          immediate predecessor (genesis block will be excluded)        */
    SELECT
        cur.block_number                 ,
        cur.ts_micro                     AS cur_ts_micro ,
        prev.ts_micro                    AS prev_ts_micro,
        cur.ts                           AS cur_ts
    FROM
        ordered_blocks   cur
    JOIN
        ordered_blocks   prev
      ON prev.rn = cur.rn - 1            -- previous (consecutive) block
),
intervals_2023 AS (
    /* 3.  Keep only the pairs where the CURRENT block is in 2023
          (cross-day / cross-year intervals are kept)                   */
    SELECT
        DATE_TRUNC('day', cur_ts)                               AS block_day ,
        (cur_ts_micro - prev_ts_micro) / 1000000.0              AS interval_seconds
    FROM
        consecutive_pairs
    WHERE
        cur_ts BETWEEN '2023-01-01' AND '2023-12-31 23:59:59.999'
)
SELECT
    block_day                                   AS "date",
    ROUND(AVG(interval_seconds), 4)             AS "avg_block_interval_seconds"
FROM
    intervals_2023
GROUP BY
    block_day
ORDER BY
    block_day
LIMIT 10;