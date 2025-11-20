WITH "APR_TX" AS (   -- 1)  Dash transactions in April-2023
    SELECT *
    FROM CRYPTO.CRYPTO_DASH."TRANSACTIONS"
    WHERE "block_timestamp_month" = '2023-04-01'
),

-- 2)  Credits  (outputs  →  positive amounts)
"OUT_CTE" AS (
    SELECT
        ARRAY_TO_STRING("o".value:"addresses", ',')      AS "address",
        "o".value:"type"::STRING                         AS "type",
        "o".value:"value"::NUMBER(38,9)                  AS "amount"
    FROM "APR_TX"  AS  "t",
         LATERAL FLATTEN(input => "t"."outputs")  AS  "o"
),

-- 3)  Debits  (inputs  →  negative amounts)
"IN_CTE" AS (
    SELECT
        ARRAY_TO_STRING("i".value:"addresses", ',')      AS "address",
        "i".value:"type"::STRING                         AS "type",
        -1 * "i".value:"value"::NUMBER(38,9)             AS "amount"
    FROM "APR_TX"  AS  "t",
         LATERAL FLATTEN(input => "t"."inputs")   AS  "i"
),

-- 4)  Net balance per (address, type)
"BALANCES" AS (
    SELECT
        COALESCE("address",'')  AS "address",
        COALESCE("type",    '') AS "type",
        SUM("amount")           AS "balance"
    FROM (
        SELECT * FROM "OUT_CTE"
        UNION ALL
        SELECT * FROM "IN_CTE"
    )
    GROUP BY "address", "type"
),

-- 5)  Highest and lowest balances
"MAX_BAL" AS (
    SELECT * 
    FROM "BALANCES"
    ORDER BY "balance" DESC
    LIMIT 1
),
"MIN_BAL" AS (
    SELECT * 
    FROM "BALANCES"
    ORDER BY "balance" ASC
    LIMIT 1
)

-- 6)  Return the extremes
SELECT 
    "address",
    "type",
    ROUND("balance", 4) AS "balance"
FROM (
    SELECT * FROM "MAX_BAL"
    UNION ALL
    SELECT * FROM "MIN_BAL"
);