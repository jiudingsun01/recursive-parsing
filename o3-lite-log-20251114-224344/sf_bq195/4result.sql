/*  Top-10 Ethereum addresses by balance (value – sent – gas) before 2021-09-01  */
WITH
/* -----------------------------------------------------------
   Timestamp of 2021-09-01 00:00:00 UTC expressed in µs
------------------------------------------------------------*/
"cutoff" AS (
    SELECT 1630454400000000::NUMBER AS "ts"
),

/* -----------------------------------------------------------
   Pull all successful transactions before the cut-off
------------------------------------------------------------*/
"tx" AS (
    SELECT
        "from_address",
        "to_address",
        "value",
        "gas",
        "gas_price"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRANSACTIONS t, "cutoff" c
    WHERE t."receipt_status" = 1
      AND t."block_timestamp" < c."ts"
),

/* -----------------------------------------------------------
   Convert each transaction into balance deltas:
      • sender  : –(value + gas * gas_price)
      • receiver: + value
------------------------------------------------------------*/
"deltas" AS (
    /* sender side */
    SELECT
        "from_address"                   AS "address",
        -1 * ( "value" + ("gas" * "gas_price") )  AS "delta"
    FROM "tx"
    WHERE "from_address" IS NOT NULL

    UNION ALL

    /* receiver side */
    SELECT
        "to_address"                     AS "address",
        "value"                          AS "delta"
    FROM "tx"
    WHERE "to_address" IS NOT NULL
),

/* -----------------------------------------------------------
   Aggregate to obtain final balance per address
------------------------------------------------------------*/
"balances" AS (
    SELECT
        "address",
        SUM("delta") AS "balance"
    FROM "deltas"
    GROUP BY "address"
)

/* -----------------------------------------------------------
   Return the 10 largest balances
------------------------------------------------------------*/
SELECT
    "address",
    TO_DECIMAL("balance", 38, 4) AS "balance"
FROM "balances"
ORDER BY "balance" DESC
LIMIT 10;