WITH
/* ------------------------------------------------------------------
1. timestamp (micro-seconds) for 2021-09-01 00:00:00 UTC
------------------------------------------------------------------ */
params AS (
    SELECT 1630454400000000::NUMBER               AS "cutoff_ts"
),

/* ------------------------------------------------------------------
2. address that sent (= initiated) the most successful transactions
   before the cut-off moment
------------------------------------------------------------------ */
top_sender AS (
    SELECT
        "from_address"      AS "addr",
        COUNT(*)            AS "tx_cnt"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS" t
    WHERE t."receipt_status" = 1
      AND t."block_timestamp" < (SELECT "cutoff_ts" FROM params)
    GROUP BY "from_address"
    ORDER BY "tx_cnt" DESC
    LIMIT 1
),

/* ------------------------------------------------------------------
3. All successful traces except those whose call_type is
   delegatecall / callcode / staticcall
------------------------------------------------------------------ */
filtered_traces AS (
    SELECT *
    FROM CRYPTO.CRYPTO_ETHEREUM."TRACES"
    WHERE "status" = 1
      AND (
              "trace_type" <> 'call'
           OR ("call_type" IS NULL OR "call_type" NOT IN ('delegatecall','callcode','staticcall'))
      )
),

/* ------------------------------------------------------------------
4. Incoming value (Wei)
------------------------------------------------------------------ */
incoming AS (
    SELECT
        SUM(COALESCE("value",0)) AS "in_wei"
    FROM filtered_traces ft
    JOIN top_sender s
      ON LOWER(ft."to_address") = LOWER(s."addr")
),

/* ------------------------------------------------------------------
5. Outgoing value (Wei)
------------------------------------------------------------------ */
outgoing AS (
    SELECT
        SUM(COALESCE("value",0)) AS "out_wei"
    FROM filtered_traces ft
    JOIN top_sender s
      ON LOWER(ft."from_address") = LOWER(s."addr")
),

/* ------------------------------------------------------------------
6. Miner / uncle rewards received by the address (Wei)
------------------------------------------------------------------ */
rewards AS (
    SELECT
        SUM(COALESCE("value",0)) AS "reward_wei"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRACES" r
    JOIN top_sender s
      ON LOWER(r."to_address") = LOWER(s."addr")
    WHERE r."trace_type" = 'reward'
),

/* ------------------------------------------------------------------
7. Gas fees actually paid (gas_used * effective_gas_price) by the address (Wei)
   – use the root trace (trace_type = 'call' and call_type = 'call' or NULL)
------------------------------------------------------------------ */
gas_spent AS (
    SELECT
        SUM( COALESCE(rt."gas_used",0) *
             COALESCE(tx."receipt_effective_gas_price", tx."gas_price", 0) ) AS "gas_wei"
    FROM top_sender           s
    JOIN CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS" tx
          ON LOWER(tx."from_address") = LOWER(s."addr")
    LEFT JOIN CRYPTO.CRYPTO_ETHEREUM."TRACES" rt
          ON  rt."transaction_hash" = tx."hash"
          AND rt."trace_type" = 'call'
          AND (rt."call_type" IS NULL OR rt."call_type" = 'call')
),

/* ------------------------------------------------------------------
8. Assemble all parts and convert Wei → Ether (1 ETH = 1e18 Wei)
------------------------------------------------------------------ */
balances AS (
    SELECT
        ( COALESCE(i."in_wei",0)
        + COALESCE(r."reward_wei",0)
        - COALESCE(o."out_wei",0)
        - COALESCE(g."gas_wei",0) ) / 1e18      AS "final_balance_eth"
    FROM incoming  i,
         outgoing  o,
         rewards   r,
         gas_spent g
)

SELECT
    s."addr"             AS "address",
    ROUND(b."final_balance_eth", 4) AS "final_balance_eth"
FROM top_sender s
CROSS JOIN balances b;