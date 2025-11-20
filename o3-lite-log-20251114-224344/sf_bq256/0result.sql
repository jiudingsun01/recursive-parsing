WITH top_sender AS (
    /* 1. Address that initiated the most successful (receipt_status = 1) txs
       before 2021-09-01 00:00:00 UTC (= 1630454400 s = 1630454400000000 µs) */
    SELECT
        "from_address"     AS addr,
        COUNT(*)           AS tx_cnt
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS"
    WHERE "block_timestamp" < 1630454400000000   -- 2021-09-01 00:00:00 UTC in µs
      AND "receipt_status" = 1
      AND "from_address" IS NOT NULL
    GROUP BY "from_address"
    ORDER BY tx_cnt DESC
    LIMIT 1
),
/* 2. Aggregate every value-moving trace (exclude delegatecall / callcode / staticcall)
      and keep only successful traces (status = 1) plus all miner rewards / genesis */
trace_flows AS (
    SELECT
        ts.addr,
        SUM( CASE WHEN tr."to_address"   = ts.addr THEN tr."value" ELSE 0 END ) AS incoming_wei,
        SUM( CASE WHEN tr."from_address" = ts.addr THEN tr."value" ELSE 0 END ) AS outgoing_wei
    FROM CRYPTO.CRYPTO_ETHEREUM."TRACES" tr
    JOIN top_sender ts ON  tr."to_address" = ts.addr
                       OR tr."from_address" = ts.addr
                       OR (tr."trace_type" IN ('reward','genesis') AND tr."to_address" = ts.addr)
    WHERE
          ( tr."trace_type" <> 'call'
            OR ( tr."trace_type" = 'call'
                 AND ( tr."call_type" IS NULL
                       OR tr."call_type" NOT IN ('delegatecall','callcode','staticcall') ) ) )
      AND ( tr."status" = 1 OR tr."trace_type" IN ('reward','genesis') )
    GROUP BY ts.addr
),
/* 3. Gas fees the address paid in all its transactions (successful or not, value lost anyway) */
gas_fees AS (
    SELECT
        ts.addr,
        SUM( COALESCE(tx."gas",0) * COALESCE(tx."receipt_effective_gas_price",0) ) AS gas_spent_wei
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS" tx
    JOIN top_sender ts ON tx."from_address" = ts.addr
    GROUP BY ts.addr
)
/* 4. Final balance = incoming ‑ outgoing ‑ gas fees, converted to Ether */
SELECT
    ts.addr                               AS "address",
    ROUND( ( COALESCE(tf.incoming_wei,0)
           - COALESCE(tf.outgoing_wei,0)
           - COALESCE(gf.gas_spent_wei,0) ) / 1e18 , 4)  AS "final_balance_eth"
FROM top_sender ts
LEFT JOIN trace_flows tf ON tf.addr = ts.addr
LEFT JOIN gas_fees   gf ON gf.addr = ts.addr;