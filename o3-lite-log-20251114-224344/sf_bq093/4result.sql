WITH
/* 1. Successful external transactions in Ethereum Classic on 2016-10-14 (UTC) */
tx AS (
    SELECT
        "block_timestamp",
        "from_address",
        "to_address",
        "value",
        "gas",
        "gas_price"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC."TRANSACTIONS"
    WHERE "receipt_status" = 1
      AND DATE(TO_TIMESTAMP("block_timestamp" / 1000000)) = '2016-10-14'
),

/* 2. Miner (coinbase) address for every block of that day                       */
miners AS (
    SELECT
        "block_timestamp",
        MIN("to_address") AS "MINER_ADDRESS"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC."TRACES"
    WHERE "trace_type" = 'reward'
      AND "status" = 1
      AND DATE(TO_TIMESTAMP("block_timestamp" / 1000000)) = '2016-10-14'
    GROUP BY "block_timestamp"
),

/* 3. Attach miner address to each transaction                                   */
tx_with_miner AS (
    SELECT
        t.*,
        m."MINER_ADDRESS"
    FROM tx AS t
    LEFT JOIN miners AS m
      ON t."block_timestamp" = m."block_timestamp"
),

/* 4. Expand into balance-change rows (sender, receiver, miner)                  */
balance_changes AS (
    /* Sender: pays value + fee (negative) */
    SELECT
        "from_address"                                         AS address,
        -1 * (COALESCE("value",0) + COALESCE("gas",0)*COALESCE("gas_price",0)) AS delta
    FROM tx_with_miner
    WHERE "from_address" IS NOT NULL

    UNION ALL

    /* Receiver: gets value (positive) */
    SELECT
        "to_address"                                           AS address,
        COALESCE("value",0)                                    AS delta
    FROM tx_with_miner
    WHERE "to_address" IS NOT NULL

    UNION ALL

    /* Miner: gets gas fee (positive) */
    SELECT
        "MINER_ADDRESS"                                        AS address,
        COALESCE("gas",0)*COALESCE("gas_price",0)              AS delta
    FROM tx_with_miner
    WHERE "MINER_ADDRESS" IS NOT NULL
),

/* 5. Net change per address                                                     */
agg AS (
    SELECT
        address,
        SUM(delta) AS net_change
    FROM balance_changes
    GROUP BY address
)

/* 6. Return minimum and maximum net balance changes                             */
SELECT
    MIN(net_change) AS "min_net_change",
    MAX(net_change) AS "max_net_change"
FROM agg;