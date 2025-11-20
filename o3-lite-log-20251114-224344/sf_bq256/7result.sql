WITH cutoff AS (   /* September 1, 2021 00:00:00 UTC              */
    SELECT TO_TIMESTAMP_NTZ('2021-09-01 00:00:00') AS "ts"
),

/*-------------------------------------------------------
  1. Address that sent the most successful transactions
-------------------------------------------------------*/
top_initiator AS (
    SELECT
        "from_address"  AS "address"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS", cutoff
    WHERE "receipt_status" = 1
      AND TO_TIMESTAMP_NTZ("block_timestamp" / 1000000) < cutoff."ts"
    GROUP BY "from_address"
    ORDER BY COUNT(*) DESC
    LIMIT 1
),

/*-------------------------------------------------------
  2. Incoming / outgoing value transfers in TRACES
     (exclude delegatecall / callcode / staticcall)
-------------------------------------------------------*/
trace_flows AS (
    SELECT
        SUM(
            CASE WHEN t."to_address" = a."address"
                 THEN COALESCE(t."value", 0) ELSE 0 END
        ) AS "incoming_wei",
        SUM(
            CASE WHEN t."from_address" = a."address"
                 THEN COALESCE(t."value", 0) ELSE 0 END
        ) AS "outgoing_wei"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRACES" t
    JOIN top_initiator a
         ON t."to_address" = a."address"
         OR t."from_address" = a."address"
    JOIN cutoff c
         ON TO_TIMESTAMP_NTZ(t."block_timestamp" / 1000000) < c."ts"
    WHERE t."call_type" IS NULL
       OR t."call_type" NOT IN ('delegatecall','callcode','staticcall')
),

/*-------------------------------------------------------
  3. Gas fees (gas_used not in TRACES table; use gas field
     from TRANSACTIONS multiplied by effective gas price)
-------------------------------------------------------*/
gas_fees AS (
    SELECT
        SUM(
            tx."gas" * COALESCE(tx."receipt_effective_gas_price",
                                tx."gas_price", 0)
        ) AS "gas_spent_wei"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS" tx
    JOIN top_initiator a
         ON tx."from_address" = a."address"
    JOIN cutoff c
         ON TO_TIMESTAMP_NTZ(tx."block_timestamp" / 1000000) < c."ts"
)

/*-------------------------------------------------------
  4. Final balance in Ether (1 ETH = 1e18 Wei)
-------------------------------------------------------*/
SELECT
    a."address",
    ROUND(
        (t."incoming_wei" - t."outgoing_wei" - g."gas_spent_wei") / 1e18,
        4
    ) AS "final_balance_eth"
FROM top_initiator a
CROSS JOIN trace_flows t
CROSS JOIN gas_fees  g;