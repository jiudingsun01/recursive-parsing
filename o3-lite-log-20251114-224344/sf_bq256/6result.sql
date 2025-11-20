WITH
/* 1. Timestamp of 2021-09-01 00:00:00 UTC in micro-seconds */
"CUTOFF" AS (
    SELECT 1630454400000000 AS "TS"
),

/* 2. Find the address that initiated the greatest number of *
 *    successful traces (transactions) before the cutoff,    *
 *    ignoring delegatecall / callcode / staticcall calls     */
"TOP_ADDR" AS (
    SELECT
        LOWER("from_address")   AS "ADDRESS",
        COUNT(*)                AS "TX_CNT"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "block_timestamp" <  (SELECT "TS" FROM "CUTOFF")
      AND "status"      = 1
      AND "trace_type"  = 'call'
      AND COALESCE("call_type", 'call') NOT IN ('delegatecall','callcode','staticcall')
      AND "from_address" IS NOT NULL
    GROUP BY "from_address"
    QUALIFY ROW_NUMBER() OVER (ORDER BY "TX_CNT" DESC) = 1
),

/* 3. All value-moving traces (exclude delegate/callcode/static) */
"FILTERED_TRACES" AS (
    SELECT
        LOWER("from_address")   AS "FROM_ADDR",
        LOWER("to_address")     AS "TO_ADDR",
        CAST("value" AS NUMBER(38,0)) AS "VALUE_WEI"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "block_timestamp" <  (SELECT "TS" FROM "CUTOFF")
      AND "status" = 1
      AND NOT ( "trace_type" = 'call'
                AND COALESCE("call_type", 'call') IN ('delegatecall','callcode','staticcall') )
),

/* 4. Wei received by the top address */
"IN_WEI" AS (
    SELECT SUM("VALUE_WEI") AS "TOTAL_IN_WEI"
    FROM "FILTERED_TRACES" FT
    JOIN "TOP_ADDR" TA
      ON FT."TO_ADDR" = TA."ADDRESS"
),

/* 5. Wei sent out by the top address */
"OUT_WEI" AS (
    SELECT SUM("VALUE_WEI") AS "TOTAL_OUT_WEI"
    FROM "FILTERED_TRACES" FT
    JOIN "TOP_ADDR" TA
      ON FT."FROM_ADDR" = TA."ADDRESS"
),

/* 6. Gas fees (gas * effective_gas_price) paid by the top address */
"GAS_SPENT" AS (
    SELECT
        SUM("gas" * "receipt_effective_gas_price") AS "TOTAL_GAS_WEI"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRANSACTIONS TX
    JOIN "TOP_ADDR" TA
      ON LOWER(TX."from_address") = TA."ADDRESS"
    WHERE TX."block_timestamp" < (SELECT "TS" FROM "CUTOFF")
      AND TX."receipt_status" = 1
)

/* 7. Compute final balance in Ether (1 Ether = 1e18 Wei) */
SELECT
    TA."ADDRESS"                                            AS "ETH_ADDRESS",
    ROUND(
          ( COALESCE(INW."TOTAL_IN_WEI",  0)
          - COALESCE(OUTW."TOTAL_OUT_WEI", 0)
          - COALESCE(GS."TOTAL_GAS_WEI",   0) )
          / 1e18,
          4
    )                                                       AS "FINAL_BALANCE_ETHER"
FROM "TOP_ADDR"  TA
LEFT JOIN "IN_WEI"   INW ON 1=1
LEFT JOIN "OUT_WEI" OUTW ON 1=1
LEFT JOIN "GAS_SPENT"  GS ON 1=1;