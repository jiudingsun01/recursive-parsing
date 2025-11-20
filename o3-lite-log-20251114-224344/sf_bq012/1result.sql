WITH trace_transfers AS (
    /* Successful native-ETH transfers from traces
       (exclude delegatecall, callcode and staticcall) */
    SELECT  LOWER("from_address") AS addr,
            -CAST("value" AS NUMBER(38,0)) AS delta
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES
    WHERE   "status" = 1
      AND   "value" IS NOT NULL
      AND   "value" <> 0
      AND   "trace_type" IN ('call', 'create', 'suicide')
      AND  ( "call_type" IS NULL
             OR UPPER("call_type") NOT IN ('DELEGATECALL', 'CALLCODE', 'STATICCALL') )
      AND   "from_address" IS NOT NULL

    UNION ALL

    SELECT  LOWER("to_address") AS addr,
            CAST("value" AS NUMBER(38,0)) AS delta
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES
    WHERE   "status" = 1
      AND   "value" IS NOT NULL
      AND   "value" <> 0
      AND   "trace_type" IN ('call', 'create', 'suicide')
      AND  ( "call_type" IS NULL
             OR UPPER("call_type") NOT IN ('DELEGATECALL', 'CALLCODE', 'STATICCALL') )
      AND   "to_address" IS NOT NULL
),
/* Gas fees paid by transaction senders (negative) */
tx_fee_deductions AS (
    SELECT  LOWER("from_address") AS addr,
            -CAST(("receipt_gas_used" * "gas_price") AS NUMBER(38,0)) AS delta
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS
    WHERE   "from_address" IS NOT NULL
      AND   "receipt_gas_used" IS NOT NULL
      AND   "gas_price" IS NOT NULL
),
/* Sum of gas fees per block -> reward to miner */
block_fees AS (
    SELECT  "block_hash",
            CAST(SUM("receipt_gas_used" * "gas_price") AS NUMBER(38,0)) AS fee_sum
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS
    WHERE   "receipt_gas_used" IS NOT NULL
      AND   "gas_price" IS NOT NULL
    GROUP BY "block_hash"
),
miner_rewards AS (
    SELECT  LOWER(b."miner") AS addr,
            f.fee_sum        AS delta
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.BLOCKS b
    JOIN    block_fees f
          ON f."block_hash" = b."hash"
    WHERE   b."miner" IS NOT NULL
),
/* Combine all balance-affecting deltas */
all_deltas AS (
    SELECT * FROM trace_transfers
    UNION ALL
    SELECT * FROM tx_fee_deductions
    UNION ALL
    SELECT * FROM miner_rewards
),
/* Net balance per address */
balances AS (
    SELECT  addr,
            SUM(delta) AS balance_wei
    FROM    all_deltas
    WHERE   addr IS NOT NULL
      AND   addr <> '0x0000000000000000000000000000000000000000'
    GROUP BY addr
),
/* Top 10 addresses by highest balance */
top10 AS (
    SELECT  balance_wei
    FROM    balances
    ORDER BY balance_wei DESC
    LIMIT 10
)
/* Average balance (in quadrillions of Wei) of top 10 addresses */
SELECT  ROUND(AVG(balance_wei) / 1e15, 2) AS "average_balance_quadrillions"
FROM    top10;