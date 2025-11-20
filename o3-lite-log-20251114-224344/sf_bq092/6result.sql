WITH txns AS (      -- all Dash transactions in April-2023
    SELECT *
    FROM CRYPTO.CRYPTO_DASH.TRANSACTIONS
    WHERE "block_timestamp_month" = '2023-04-01'
),

/* 1.  Credits (outputs) →  +amount  */
outputs AS (
    SELECT
        ARRAY_TO_STRING(f.value:"addresses", ',')          AS "address",
        f.value:"type"::STRING                             AS "type",
        (f.value:"value")::NUMBER                          AS "amount"   -- credit
    FROM txns
    ,    LATERAL FLATTEN( input => txns."outputs" ) f
),

/* 2.  Debits (inputs) →  ‑amount  */
inputs AS (
    SELECT
        ARRAY_TO_STRING(f.value:"addresses", ',')          AS "address",
        f.value:"type"::STRING                             AS "type",
        - (f.value:"value")::NUMBER                        AS "amount"   -- debit
    FROM txns
    ,    LATERAL FLATTEN( input => txns."inputs" ) f
),

/* 3.  Combine debits and credits */
all_movements AS (
    SELECT * FROM outputs
    UNION ALL
    SELECT * FROM inputs
),

/* 4.  Net balance per (address , type) */
balances AS (
    SELECT
        "address",
        "type",
        SUM("amount") AS "balance"
    FROM all_movements
    GROUP BY
        "address",
        "type"
),

/* 5.  Pick highest & lowest balances */
ranked AS (
    SELECT
        'highest'                AS rank_label,
        "address",
        "type",
        "balance",
        ROW_NUMBER() OVER (ORDER BY "balance" DESC) AS rn
    FROM balances

    UNION ALL

    SELECT
        'lowest'                 AS rank_label,
        "address",
        "type",
        "balance",
        ROW_NUMBER() OVER (ORDER BY "balance" ASC)  AS rn
    FROM balances
)

SELECT
    rank_label  AS "balance_type",
    "address",
    "type",
    TO_DECIMAL("balance", 38, 4) AS "balance"
FROM ranked
WHERE rn = 1
ORDER BY "balance" DESC;