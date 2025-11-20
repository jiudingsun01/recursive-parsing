WITH 

-- 1. All successful (receipt_status = 1) Ethereum Classic transactions
--    that were included in blocks on 14-Oct-2016 (UTC)
"txs" AS (
    SELECT
        "block_timestamp",
        LOWER("from_address") AS "from_addr",
        LOWER("to_address")   AS "to_addr",
        COALESCE("value", 0)  AS "value_wei",
        COALESCE("gas",   0)  AS "gas_limit",
        COALESCE("gas_price",0) AS "gas_price"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC."TRANSACTIONS"
    WHERE "receipt_status" = 1
      AND "block_timestamp" >= 1476403200000000   -- 2016-10-14 00:00:00 UTC
      AND "block_timestamp" <  1476489600000000   -- 2016-10-15 00:00:00 UTC
),

-- 2. Gas fee each tx pays (= gas_limit * gas_price)
"txs_with_fee" AS (
    SELECT
        t.*,
        ("gas_limit" * "gas_price") AS "gas_fee"
    FROM "txs" t
),

-- 3. Find (one) miner address per block (take the reward trace
--    with the largest value in that block)
"block_miners" AS (
    SELECT
        LOWER("to_address") AS "miner",
        "block_timestamp"
    FROM (
        SELECT 
            "block_timestamp",
            "to_address",
            "value",
            ROW_NUMBER() OVER (PARTITION BY "block_timestamp" ORDER BY "value" DESC) AS rn
        FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC."TRACES"
        WHERE "trace_type" = 'reward'
          AND "status" = 1
          AND "block_timestamp" >= 1476403200000000
          AND "block_timestamp" <  1476489600000000
          AND "to_address" IS NOT NULL
    )
    WHERE rn = 1       -- choose the primary miner reward in the block
),

-- 4. Balance deltas per address coming from receiving ETC
"recv_deltas" AS (
    SELECT
        "to_addr"         AS "address",
        SUM("value_wei")  AS "delta"
    FROM "txs_with_fee"
    WHERE "to_addr" IS NOT NULL
    GROUP BY "to_addr"
),

-- 5. Balance deltas per address coming from sending ETC and paying gas
"send_deltas" AS (
    SELECT
        "from_addr"                              AS "address",
        SUM( - "value_wei" - "gas_fee")          AS "delta"
    FROM "txs_with_fee"
    GROUP BY "from_addr"
),

-- 6. Gas fees credited to miners
"miner_fee_deltas" AS (
    SELECT
        bm."miner"       AS "address",
        SUM(t."gas_fee") AS "delta"
    FROM "txs_with_fee" t
    JOIN "block_miners" bm
      ON bm."block_timestamp" = t."block_timestamp"
    GROUP BY bm."miner"
),

-- 7. Union all deltas and aggregate to net change per address
"all_deltas" AS (
    SELECT * FROM "recv_deltas"
    UNION ALL
    SELECT * FROM "send_deltas"
    UNION ALL
    SELECT * FROM "miner_fee_deltas"
),
"net_changes" AS (
    SELECT
        "address",
        SUM("delta") AS "net_change_wei"
    FROM "all_deltas"
    GROUP BY "address"
)

-- 8. Final result: maximum & minimum net balance changes on 14-Oct-2016
SELECT
    MAX("net_change_wei") AS "MAX_NET_CHANGE_WEI",
    MIN("net_change_wei") AS "MIN_NET_CHANGE_WEI"
FROM "net_changes";