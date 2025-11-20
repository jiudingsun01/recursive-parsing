WITH
/*---------------------------------------------------------------
  Constant for the cut-off timestamp (2021-09-01 00:00:00 UTC)
----------------------------------------------------------------*/
CONST AS (
    SELECT 1630454400000000::NUMBER AS "cutoff_ts"      -- micro-seconds
),
/*---------------------------------------------------------------
  Successful trace value movements (single table scan)
----------------------------------------------------------------*/
TRACE_NET AS (
    SELECT
        LOWER("to_address")   AS "to_addr",
        LOWER("from_address") AS "from_addr",
        "value"               AS "val"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES, CONST
    WHERE  "status" = 1
       AND ("call_type" IS NULL OR "call_type" = 'call')
       AND "block_timestamp" < "cutoff_ts"
       AND "value" IS NOT NULL AND "value" <> 0          -- drop zero-value rows
       AND ("to_address" IS NOT NULL OR "from_address" IS NOT NULL)
),
/*---------------------------------------------------------------
  Split incoming (+) and outgoing (-) legs
----------------------------------------------------------------*/
TRACE_FLOWS AS (
    SELECT "to_addr"   AS "address",  "val"      AS "amount" FROM TRACE_NET
    UNION ALL
    SELECT "from_addr" AS "address", - "val"     AS "amount" FROM TRACE_NET
),
/*---------------------------------------------------------------
  Gas fees paid in successful transactions (negative amounts)
----------------------------------------------------------------*/
TX_FEES AS (
    SELECT
        LOWER("from_address")                              AS "address",
        - (COALESCE("gas_price",0) * COALESCE("gas",0))    AS "amount"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRANSACTIONS, CONST
    WHERE  "receipt_status" = 1
       AND "block_timestamp" < "cutoff_ts"
       AND COALESCE("gas_price",0) > 0
       AND COALESCE("gas",0) > 0
       AND "from_address" IS NOT NULL
),
/*---------------------------------------------------------------
  Combine all monetary flows
----------------------------------------------------------------*/
ALL_FLOWS AS (
    SELECT * FROM TRACE_FLOWS
    UNION ALL
    SELECT * FROM TX_FEES
)
/*---------------------------------------------------------------
  Final balances & top 10 addresses
----------------------------------------------------------------*/
SELECT
    "address",
    ROUND(SUM("amount"), 4) AS "balance"
FROM ALL_FLOWS
GROUP BY "address"
ORDER BY "balance" DESC
LIMIT 10;