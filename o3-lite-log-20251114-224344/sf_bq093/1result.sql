WITH base_tx AS (   -- 1. Successful (receipt_status = 1) external transactions on 14-Oct-2016
    SELECT
        "block_timestamp",
        "from_address",
        "to_address",
        "value",
        COALESCE("gas",0)        AS gas_limit,
        COALESCE("gas_price",0)  AS gas_price,
        COALESCE("gas",0) * COALESCE("gas_price",0) AS fee   -- gas fee = gas_limit * gas_price
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC."TRANSACTIONS"
    WHERE "receipt_status" = 1
      AND TO_DATE(TO_TIMESTAMP("block_timestamp", 6)) = '2016-10-14'
),  -- 2. Balance deltas for senders (credits) and receivers (debits)
sender_deltas AS (
    SELECT
        "from_address"                            AS address,
        - ( "value" + fee )                       AS delta
    FROM base_tx
    WHERE "from_address" IS NOT NULL
),
receiver_deltas AS (
    SELECT
        "to_address"                              AS address,
        "value"                                   AS delta
    FROM base_tx
    WHERE "to_address" IS NOT NULL
),  -- 3. Determine miner for each block (pick the largest reward trace per block) …
miner_per_block AS (
    SELECT
        "block_timestamp",
        "to_address"      AS miner_address
    FROM (
        SELECT
            "block_timestamp",
            "to_address",
            "value",
            ROW_NUMBER() OVER (PARTITION BY "block_timestamp" ORDER BY "value" DESC) AS rn
        FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC."TRACES"
        WHERE TO_DATE(TO_TIMESTAMP("block_timestamp", 6)) = '2016-10-14'
          AND "trace_type" = 'reward'
          AND "status" = 1
          AND "to_address" IS NOT NULL
    )
    WHERE rn = 1        -- keep the main block-reward recipient (assumed miner)
),  -- 4. Aggregate total fees per block & credit them to the miner
block_fees AS (
    SELECT
        "block_timestamp",
        SUM(fee) AS total_fee
    FROM base_tx
    GROUP BY "block_timestamp"
),
miner_deltas AS (
    SELECT
        mp.miner_address  AS address,
        bf.total_fee      AS delta
    FROM block_fees bf
    JOIN miner_per_block mp
      ON bf."block_timestamp" = mp."block_timestamp"
),  -- 5. Union all deltas and get net change per address
all_deltas AS (
    SELECT * FROM sender_deltas
    UNION ALL
    SELECT * FROM receiver_deltas
    UNION ALL
    SELECT * FROM miner_deltas
),
net_changes AS (
    SELECT
        address,
        SUM(delta) AS net_change
    FROM all_deltas
    GROUP BY address
)
-- 6. Return maximum gain and maximum loss (net balance changes) for the day
SELECT
    MAX(net_change) AS "MAX_NET_BALANCE_CHANGE",
    MIN(net_change) AS "MIN_NET_BALANCE_CHANGE"
FROM net_changes;