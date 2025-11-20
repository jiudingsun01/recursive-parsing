WITH "UNION_IO" AS (
    /* Credits (outputs) */
    SELECT
        "type"                      AS "ADDRESS_TYPE",
        CAST("value" AS NUMBER)     AS "AMOUNT",
        1                           AS "SIGN"
    FROM CRYPTO.CRYPTO_BITCOIN_CASH."OUTPUTS"
    WHERE "block_timestamp" >= 1393632000000000   -- 2014-03-01 00:00:00 UTC
      AND "block_timestamp" <  1396310400000000   -- 2014-04-01 00:00:00 UTC

    UNION ALL
    
    /* Debits (inputs) */
    SELECT
        "type"                      AS "ADDRESS_TYPE",
        CAST("value" AS NUMBER)     AS "AMOUNT",
        -1                          AS "SIGN"
    FROM CRYPTO.CRYPTO_BITCOIN_CASH."INPUTS"
    WHERE "block_timestamp" >= 1393632000000000   -- 2014-03-01 00:00:00 UTC
      AND "block_timestamp" <  1396310400000000   -- 2014-04-01 00:00:00 UTC
),
"BALANCES" AS (
    SELECT
        "ADDRESS_TYPE",
        SUM("AMOUNT" * "SIGN") AS "FINAL_BALANCE"
    FROM "UNION_IO"
    GROUP BY "ADDRESS_TYPE"
)
SELECT
    MAX("FINAL_BALANCE") AS "MAX_FINAL_BALANCE",
    MIN("FINAL_BALANCE") AS "MIN_FINAL_BALANCE"
FROM "BALANCES";