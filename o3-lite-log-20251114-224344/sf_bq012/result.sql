WITH

-- 1. ETH transfers inside successful traces (exclude reward traces and disallowed call types)
trace_deltas AS (
    SELECT
        LOWER("from_address") AS address,
        -SUM("value") AS delta_wei
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES
    WHERE "status" = 1
      AND "trace_type" <> 'reward'
      AND ("call_type" IS NULL OR "call_type" NOT IN ('delegatecall','callcode','staticcall'))
      AND "from_address" IS NOT NULL
    GROUP BY LOWER("from_address")

    UNION ALL

    SELECT
        LOWER("to_address")   AS address,
        SUM("value")          AS delta_wei
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES
    WHERE "status" = 1
      AND "trace_type" <> 'reward'
      AND ("call_type" IS NULL OR "call_type" NOT IN ('delegatecall','callcode','staticcall'))
      AND "to_address" IS NOT NULL
    GROUP BY LOWER("to_address")
),

-- 2. Miner income from gas fees (sum of gas_price * gas_used for all txs in miner’s blocks)
miner_fee_rewards AS (
    SELECT
        LOWER(b."miner")                               AS address,
        SUM(t."gas_price" * t."receipt_gas_used") AS delta_wei
    FROM  ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS t
    JOIN  ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.BLOCKS       b
          ON t."block_hash" = b."hash"
    WHERE t."receipt_gas_used" IS NOT NULL
    GROUP BY LOWER(b."miner")
),

-- 3. Gas fees paid (deducted) from transaction senders
sender_gas_costs AS (
    SELECT
        LOWER("from_address")                      AS address,
        -SUM("gas_price" * "receipt_gas_used") AS delta_wei
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS
    WHERE "receipt_gas_used" IS NOT NULL
      AND "from_address" IS NOT NULL
    GROUP BY LOWER("from_address")
),

-- 4. Combine all balance changes
all_deltas AS (
    SELECT * FROM trace_deltas
    UNION ALL
    SELECT * FROM miner_fee_rewards
    UNION ALL
    SELECT * FROM sender_gas_costs
),

-- 5. Net balance per address
balances AS (
    SELECT
        address,
        SUM(delta_wei) AS net_wei
    FROM all_deltas
    WHERE address <> '0x0000000000000000000000000000000000000000'
    GROUP BY address
),

-- 6. Top 10 addresses by net balance
top10 AS (
    SELECT
        net_wei
    FROM balances
    ORDER BY net_wei DESC
    LIMIT 10
)

-- 7. Average balance of top 10 (in quadrillions, i.e., divide by 10^15) rounded to two decimals
SELECT
    ROUND(AVG(net_wei / 1e15), 2) AS "average_balance_quadrillions"
FROM top10;