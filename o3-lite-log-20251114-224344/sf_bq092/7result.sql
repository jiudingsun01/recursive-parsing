WITH "TX" AS (
    /* keep only transactions from April-2023 */
    SELECT *
    FROM CRYPTO.CRYPTO_DASH."TRANSACTIONS"
    WHERE "block_timestamp_month" = '2023-04-01'
),
/* credits (outputs) are positive */
"CREDITS" AS (
    SELECT
        ARRAY_TO_STRING("O".value:"addresses", ',')        AS "ADDRESS",
        "O".value:"type"::STRING                           AS "TYPE",
        "O".value:"value"::NUMBER                          AS "AMOUNT"
    FROM "TX",
         LATERAL FLATTEN(INPUT => "TX"."outputs") AS "O"
),
/* debits (inputs) are negative */
"DEBITS" AS (
    SELECT
        ARRAY_TO_STRING("I".value:"addresses", ',')        AS "ADDRESS",
        "I".value:"type"::STRING                           AS "TYPE",
        -("I".value:"value"::NUMBER)                       AS "AMOUNT"
    FROM "TX",
         LATERAL FLATTEN(INPUT => "TX"."inputs") AS "I"
),
/* combine and calculate net balance per address & type */
"BALANCES" AS (
    SELECT
        "ADDRESS",
        "TYPE",
        SUM("AMOUNT") AS "BALANCE"
    FROM (
        SELECT * FROM "CREDITS"
        UNION ALL
        SELECT * FROM "DEBITS"
    )
    GROUP BY "ADDRESS", "TYPE"
),
/* pick the highest and lowest balances */
"EXTREMES" AS (
    SELECT *
    FROM "BALANCES"
    QUALIFY
        ROW_NUMBER() OVER (ORDER BY "BALANCE" DESC) = 1
        OR
        ROW_NUMBER() OVER (ORDER BY "BALANCE" ASC)  = 1
)
SELECT *
FROM "EXTREMES"
ORDER BY "BALANCE" DESC;