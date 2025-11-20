WITH day_transactions AS (
    /* Successful top-level transactions on 14-Oct-2016 */
    SELECT
        "block_timestamp",
        CAST(TO_TIMESTAMP("block_timestamp"/1000000) AS DATE)            AS tx_date,
        "from_address",
        "to_address",
        "value",
        COALESCE("gas",0)        AS gas_limit,
        COALESCE("gas_price",0)  AS gas_price
    FROM "CRYPTO"."CRYPTO_ETHEREUM_CLASSIC"."TRANSACTIONS"
    WHERE "receipt_status" = 1
      AND CAST(TO_TIMESTAMP("block_timestamp"/1000000) AS DATE) = '2016-10-14'
), 

sender_moves AS (
    /* Sender: pays value + gas fee  -> negative change */
    SELECT
        "from_address"                          AS address,
        - ( "value" + gas_limit * gas_price )   AS delta
    FROM day_transactions
    WHERE "from_address" IS NOT NULL
),

receiver_moves AS (
    /* Receiver: gets the transferred value -> positive change */
    SELECT
        "to_address"     AS address,
        "value"          AS delta
    FROM day_transactions
    WHERE "to_address" IS NOT NULL
),

block_fees AS (
    /* Total gas fees paid in each block (sum of gas_limit * gas_price) */
    SELECT
        "block_timestamp",
        SUM( gas_limit * gas_price ) AS total_fees
    FROM day_transactions
    GROUP BY "block_timestamp"
),

block_miners AS (
    /* Identify the miner (coinbase) address for every block on the day */
    SELECT
        "block_timestamp",
        "to_address" AS miner_address
    FROM (
        SELECT
            "block_timestamp",
            "to_address",
            "value",
            ROW_NUMBER() OVER (PARTITION BY "block_timestamp"
                               ORDER BY "value" DESC) AS rn
        FROM "CRYPTO"."CRYPTO_ETHEREUM_CLASSIC"."TRACES"
        WHERE "trace_type" = 'reward'
          AND "status" = 1
          AND CAST(TO_TIMESTAMP("block_timestamp"/1000000) AS DATE) = '2016-10-14'
    )
    WHERE rn = 1          -- pick the main miner reward trace for the block
),

miner_fee_income AS (
    /* Miner receives the total gas fees of its block -> positive change */
    SELECT
        bm.miner_address      AS address,
        bf.total_fees         AS delta
    FROM block_miners  bm
    JOIN block_fees    bf
          ON bm."block_timestamp" = bf."block_timestamp"
),

all_deltas AS (
    /* Union every balance-affecting leg */
    SELECT * FROM sender_moves
    UNION ALL
    SELECT * FROM receiver_moves
    UNION ALL
    SELECT * FROM miner_fee_income
),

net_changes AS (
    /* Net balance change per address */
    SELECT
        address,
        SUM(delta) AS net_change
    FROM all_deltas
    GROUP BY address
)

SELECT
    MAX(net_change) AS max_net_balance_change,
    MIN(net_change) AS min_net_balance_change
FROM net_changes;