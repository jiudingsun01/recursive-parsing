WITH txs AS (
    /* 1. Successful, top-level transactions on 14-Oct-2016 (UTC)                      */
    SELECT
        t."block_timestamp",
        t."from_address",
        t."to_address",
        t."value",
        t."gas",
        t."gas_price",
        (t."gas" * t."gas_price")          AS gas_fee          -- gas fee (= gas * gas_price)
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC."TRANSACTIONS"  t
    WHERE COALESCE(t."receipt_status",1)=1                                    -- successful tx only
      AND TO_DATE(TO_TIMESTAMP(t."block_timestamp"/1000000)) = '2016-10-14'   -- day filter (UTC)
),
/* 2. Money out (value+fee) for senders, money in (value) for receivers        */
tx_flows AS (
    SELECT "from_address" AS address ,
           -1 * ("value" + gas_fee)  AS delta
    FROM txs
    WHERE "from_address" IS NOT NULL

    UNION ALL

    SELECT "to_address"   AS address ,
           "value"        AS delta
    FROM txs
    WHERE "to_address" IS NOT NULL
),
/* 3. Aggregate total gas fees per block (all will be paid to that block’s miner) */
block_fee AS (
    SELECT
        "block_timestamp",
        SUM(gas_fee) AS total_gas_fee
    FROM txs
    GROUP BY "block_timestamp"
),
/* 4. Find the miner (reward trace) for each block on 14-Oct-2016               */
block_miner AS (
    SELECT
        tr."block_timestamp",
        MIN(tr."to_address") AS miner_address          -- single miner per block
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC."TRACES" tr
    WHERE tr."trace_type" = 'reward'
      AND tr."status" = 1
      AND TO_DATE(TO_TIMESTAMP(tr."block_timestamp"/1000000)) = '2016-10-14'
    GROUP BY tr."block_timestamp"
),
/* 5. Gas fees credited to miners                                               */
miner_fee AS (
    SELECT
        bm.miner_address AS address,
        bf.total_gas_fee AS delta
    FROM block_fee bf
    JOIN block_miner bm
      ON bf."block_timestamp" = bm."block_timestamp"
),
/* 6. Combine all deltas and calculate net balance change per address           */
all_deltas AS (
    SELECT address, SUM(delta) AS net_change
    FROM (
        SELECT * FROM tx_flows
        UNION ALL
        SELECT * FROM miner_fee
    )
    WHERE address IS NOT NULL
    GROUP BY address
)
/* 7. Final answer: maximum & minimum net balance changes                       */
SELECT
    MAX(net_change) AS "max_net_balance_change",
    MIN(net_change) AS "min_net_balance_change"
FROM all_deltas;