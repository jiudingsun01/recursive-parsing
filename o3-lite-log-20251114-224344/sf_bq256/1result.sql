WITH
/* -----------------------------------------------------------------
   1. Keep only successful traces before 1 Sep 2021 that are NOT
      delegatecall / callcode / staticcall
------------------------------------------------------------------*/
valid_traces AS (
    SELECT
        "from_address",
        "to_address",
        "value",
        "trace_type",
        "block_timestamp"
    FROM  CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "block_timestamp" < 1630454400000000           -- 2021-09-01 00:00:00 UTC, µs
      AND ("call_type" IS NULL 
           OR "call_type" NOT IN ('delegatecall','callcode','staticcall'))
      AND "status" = 1
),

/* -----------------------------------------------------------------
   2. Find the address that initiated the highest number of
      successful transactions (calls) in this period
------------------------------------------------------------------*/
top_initiator AS (
    SELECT  "from_address"        AS address,
            COUNT(*)              AS tx_cnt
    FROM    valid_traces
    WHERE   "trace_type" = 'call'
    GROUP BY "from_address"
    ORDER BY tx_cnt DESC
    LIMIT 1
),

/* -----------------------------------------------------------------
   3. Aggregate all incoming / outgoing transfers for that address
------------------------------------------------------------------*/
incoming AS (
    SELECT SUM("value") AS incoming_wei
    FROM   valid_traces  vt
    JOIN   top_initiator ti
           ON vt."to_address" = ti.address
),
outgoing AS (
    SELECT SUM("value") AS outgoing_wei
    FROM   valid_traces  vt
    JOIN   top_initiator ti
           ON vt."from_address" = ti.address
),

/* -----------------------------------------------------------------
   4. Miner / uncle rewards that went to the address
------------------------------------------------------------------*/
rewards AS (
    SELECT SUM("value") AS reward_wei
    FROM   CRYPTO.CRYPTO_ETHEREUM.TRACES  t
    JOIN   top_initiator                  ti
           ON t."to_address" = ti.address
    WHERE  t."block_timestamp" < 1630454400000000
      AND  t."trace_type" = 'reward'
),

/* -----------------------------------------------------------------
   5. Gas fees paid by that address
------------------------------------------------------------------*/
gas_fees AS (
    SELECT SUM( "gas" * COALESCE("receipt_effective_gas_price","gas_price") ) AS fee_wei
    FROM   CRYPTO.CRYPTO_ETHEREUM.TRANSACTIONS tx
    JOIN   top_initiator                   ti
           ON tx."from_address" = ti.address
    WHERE  tx."block_timestamp" < 1630454400000000
      AND  tx."receipt_status" = 1
)

/* -----------------------------------------------------------------
   6. Final balance in Ether
------------------------------------------------------------------*/
SELECT
    ti.address                                     AS "ETH_ADDRESS",
    ( COALESCE(inc.incoming_wei ,0)
    + COALESCE(rew.reward_wei  ,0)
    - COALESCE(out.outgoing_wei,0)
    - COALESCE(fee.fee_wei     ,0) ) 
      / 1000000000000000000                       AS "FINAL_BALANCE_ETHER"
FROM  top_initiator  ti
LEFT JOIN incoming  inc ON 1=1
LEFT JOIN outgoing  out ON 1=1
LEFT JOIN rewards   rew ON 1=1
LEFT JOIN gas_fees  fee ON 1=1;