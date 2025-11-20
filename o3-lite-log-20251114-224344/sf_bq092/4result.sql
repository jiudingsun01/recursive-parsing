WITH "txns" AS (
    SELECT *
    FROM CRYPTO.CRYPTO_DASH.TRANSACTIONS
    WHERE "block_timestamp_month" = '2023-04-01'
),
/* Outputs (credits / positive values) */
"credits" AS (
    SELECT
        ARRAY_TO_STRING(f.value:"addresses", ',')            AS "address",
        f.value:"type"::TEXT                                 AS "type",
        f.value:"value"::NUMBER                              AS "amount"
    FROM "txns",
         LATERAL FLATTEN(input => "outputs") f
),
/* Inputs (debits / negative values) */
"debits" AS (
    SELECT
        ARRAY_TO_STRING(f.value:"addresses", ',')            AS "address",
        f.value:"type"::TEXT                                 AS "type",
        -1 * f.value:"value"::NUMBER                         AS "amount"
    FROM "txns",
         LATERAL FLATTEN(input => "inputs") f
),
/* Net balance per (address, type) */
"balances" AS (
    SELECT
        "address",
        "type",
        CAST(SUM("amount") AS NUMBER(38,4)) AS "balance"
    FROM (
        SELECT * FROM "credits"
        UNION ALL
        SELECT * FROM "debits"
    )
    GROUP BY "address", "type"
),
/* Highest and lowest balances */
"extremes" AS (
    SELECT *
    FROM (
        SELECT *, ROW_NUMBER() OVER (ORDER BY "balance" DESC) AS rn
        FROM "balances"
    )
    WHERE rn = 1

    UNION ALL

    SELECT *
    FROM (
        SELECT *, ROW_NUMBER() OVER (ORDER BY "balance" ASC) AS rn
        FROM "balances"
    )
    WHERE rn = 1
)
SELECT
    "address",
    "type",
    "balance"
FROM "extremes";