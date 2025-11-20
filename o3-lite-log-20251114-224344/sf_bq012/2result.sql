WITH
/* 1. incoming value flows from successful traces (exclude delegatecall/callcode/staticcall) */
transfers_in AS (
    SELECT
        LOWER("to_address")            AS address ,
        SUM("value")                   AS in_value
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"
    WHERE "status" = 1
      AND "value" IS NOT NULL
      AND "value" > 0
      AND "to_address" IS NOT NULL
      AND LOWER("to_address") <> '0x0000000000000000000000000000000000000000'
      AND "trace_type" IN ('call','create','suicide')
      AND ( "call_type" IS NULL
            OR "call_type" NOT IN ('delegatecall','callcode','staticcall') )
    GROUP BY address
),

/* 2. outgoing value flows from the same subset of traces */
transfers_out AS (
    SELECT
        LOWER("from_address")          AS address ,
        SUM("value")                   AS out_value
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"
    WHERE "status" = 1
      AND "value" IS NOT NULL
      AND "value" > 0
      AND "from_address" IS NOT NULL
      AND LOWER("from_address") <> '0x0000000000000000000000000000000000000000'
      AND "trace_type" IN ('call','create','suicide')
      AND ( "call_type" IS NULL
            OR "call_type" NOT IN ('delegatecall','callcode','staticcall') )
    GROUP BY address
),

/* 3. gas fees paid by senders (deduction) */
gas_deductions AS (
    SELECT
        LOWER("from_address")                              AS address ,
        SUM("receipt_gas_used" * "gas_price")              AS gas_spent
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS"
    WHERE "receipt_status" = 1
      AND "from_address" IS NOT NULL
      AND LOWER("from_address") <> '0x0000000000000000000000000000000000000000'
      AND "receipt_gas_used" IS NOT NULL
      AND "gas_price" IS NOT NULL
    GROUP BY address
),

/* 4. miner rewards = sum of gas fees in each block, attributed to the block miner */
miner_rewards AS (
    SELECT
        LOWER(b."miner")                                     AS address ,
        SUM(t."receipt_gas_used" * t."gas_price")            AS gas_reward
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."BLOCKS"        b
    JOIN ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS"  t
      ON b."hash" = t."block_hash"
    WHERE b."miner" IS NOT NULL
      AND LOWER(b."miner") <> '0x0000000000000000000000000000000000000000'
      AND t."receipt_status" = 1
      AND t."receipt_gas_used" IS NOT NULL
      AND t."gas_price" IS NOT NULL
    GROUP BY address
),

/* 5. union of all addresses involved */
all_addresses AS (
    SELECT address FROM transfers_in
    UNION
    SELECT address FROM transfers_out
    UNION
    SELECT address FROM gas_deductions
    UNION
    SELECT address FROM miner_rewards
),

/* 6. compute net balance per address */
balances AS (
    SELECT
        a.address,
        COALESCE(i.in_value ,0) 
        - COALESCE(o.out_value ,0)
        - COALESCE(g.gas_spent ,0)
        + COALESCE(r.gas_reward,0)     AS net_balance
    FROM all_addresses                     a
    LEFT JOIN transfers_in    i ON a.address = i.address
    LEFT JOIN transfers_out   o ON a.address = o.address
    LEFT JOIN gas_deductions  g ON a.address = g.address
    LEFT JOIN miner_rewards   r ON a.address = r.address
),

/* 7. pick top 10 by net balance */
top10 AS (
    SELECT *
    FROM balances
    ORDER BY net_balance DESC
    LIMIT 10
)

/* 8. average balance (in quadrillions, i.e. /1e15), rounded to two decimals */
SELECT
    ROUND( AVG( net_balance / 1e15 ) , 2 ) AS "average_balance_quadrillions"
FROM top10;