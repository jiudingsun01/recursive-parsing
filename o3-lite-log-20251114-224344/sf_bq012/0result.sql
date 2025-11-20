WITH trace_flows AS (
    /* value transfers coming from successful CALL-type traces
       (exclude delegatecall / callcode / staticcall)                          */
    SELECT  LOWER("from_address") AS address,
            -SUM(COALESCE("value",0)) AS delta
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES
    WHERE   "status" = 1
      AND   "trace_type" = 'call'
      AND  ( "call_type" IS NULL 
             OR UPPER("call_type") NOT IN ('DELEGATECALL','CALLCODE','STATICCALL') )
      AND   "from_address" IS NOT NULL
      AND   LOWER("from_address") <> '0x0000000000000000000000000000000000000000'
    GROUP BY 1

    UNION ALL

    SELECT  LOWER("to_address")   AS address,
            SUM(COALESCE("value",0)) AS delta
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES
    WHERE   "status" = 1
      AND   "trace_type" = 'call'
      AND  ( "call_type" IS NULL 
             OR UPPER("call_type") NOT IN ('DELEGATECALL','CALLCODE','STATICCALL') )
      AND   "to_address" IS NOT NULL
      AND   LOWER("to_address") <> '0x0000000000000000000000000000000000000000'
    GROUP BY 1
),
tx_fees AS (
    /* compute gas fees (receipt_gas_used * gas_price) for successful txs
       and attach miner address from the containing block                     */
    SELECT  t."hash"                                  AS tx_hash,
            LOWER(t."from_address")                   AS from_addr,
            LOWER(b."miner")                          AS miner_addr,
            COALESCE(t."receipt_gas_used",0) * 
            COALESCE(t."gas_price",0)                 AS gas_fee
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS t
    JOIN    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.BLOCKS b
        ON  t."block_hash" = b."hash"
    WHERE   t."receipt_status" = 1
),
gas_flows AS (
    /* debit sender for gas fee, credit miner with same amount                */
    SELECT  from_addr  AS address,
            -SUM(gas_fee) AS delta
    FROM    tx_fees
    WHERE   from_addr IS NOT NULL
      AND   from_addr <> '0x0000000000000000000000000000000000000000'
    GROUP BY 1

    UNION ALL

    SELECT  miner_addr AS address,
            SUM(gas_fee) AS delta
    FROM    tx_fees
    WHERE   miner_addr IS NOT NULL
      AND   miner_addr <> '0x0000000000000000000000000000000000000000'
    GROUP BY 1
),
all_flows AS (
    /* combine value transfers and gas-fee related movements                  */
    SELECT * FROM trace_flows
    UNION ALL
    SELECT * FROM gas_flows
),
balances AS (
    /* net balance per address                                                */
    SELECT  address,
            SUM(delta) AS net_balance
    FROM    all_flows
    GROUP BY address
),
top10 AS (
    /* top 10 addresses by highest positive balance                           */
    SELECT  address,
            net_balance
    FROM    balances
    WHERE   net_balance > 0
    ORDER BY net_balance DESC
    LIMIT 10
)
SELECT  ROUND(AVG(net_balance) / 1e15, 2) AS "AVERAGE_BALANCE_QUADRILLIONS"
FROM    top10;