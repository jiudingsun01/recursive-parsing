WITH tx AS (
    SELECT *
    FROM CRYPTO.CRYPTO_DASH.TRANSACTIONS
    WHERE "block_timestamp_month" = DATE '2023-04-01'
),

/* Outputs are credits (positive) */
outputs AS (
    SELECT
        ARRAY_TO_STRING(out_elem.value:"addresses", ',')            AS "address",
        out_elem.value:"type"::STRING                               AS "type",
        out_elem.value:"value"::NUMBER                              AS "amount"
    FROM tx,
         LATERAL FLATTEN(input => tx."outputs")                    AS out_elem
),

/* Inputs are debits (negative) */
inputs AS (
    SELECT
        ARRAY_TO_STRING(in_elem.value:"addresses", ',')             AS "address",
        in_elem.value:"type"::STRING                                AS "type",
        -1 * in_elem.value:"value"::NUMBER                          AS "amount"
    FROM tx,
         LATERAL FLATTEN(input => tx."inputs")                     AS in_elem
),

/* Aggregate to get net balance per (address,type) */
balances AS (
    SELECT
        COALESCE("address", '') AS "address",
        COALESCE("type",    '') AS "type",
        SUM("amount")          AS "balance"
    FROM (
        SELECT * FROM outputs
        UNION ALL
        SELECT * FROM inputs
    )
    GROUP BY "address", "type"
),

/* Highest and lowest balances */
extremes AS (
    SELECT 'HIGHEST' AS "extreme", *
    FROM   (SELECT * FROM balances ORDER BY "balance" DESC LIMIT 1)

    UNION ALL

    SELECT 'LOWEST'  AS "extreme", *
    FROM   (SELECT * FROM balances ORDER BY "balance" ASC LIMIT 1)
)

SELECT
    "extreme",
    "address",
    "type",
    ROUND("balance", 4) AS "balance"
FROM extremes;