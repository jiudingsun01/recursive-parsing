WITH tx AS (
    SELECT
        "inputs",
        "outputs"
    FROM CRYPTO.CRYPTO_DASH.TRANSACTIONS
    WHERE "block_timestamp_month" = '2023-04-01'
),
/*  Inputs: debit (negative)                                                     */
input_side AS (
    SELECT
        ARRAY_TO_STRING( elem.value:"addresses"::ARRAY , ',' )        AS "address",
        elem.value:"type"::STRING                                     AS "type",
        (-1) * elem.value:"value"::DECIMAL(38,9)                      AS "amount"
    FROM tx ,
         LATERAL FLATTEN( input => tx."inputs" ) elem
),
/*  Outputs: credit (positive)                                                   */
output_side AS (
    SELECT
        ARRAY_TO_STRING( elem.value:"addresses"::ARRAY , ',' )        AS "address",
        elem.value:"type"::STRING                                     AS "type",
        elem.value:"value"::DECIMAL(38,9)                             AS "amount"
    FROM tx ,
         LATERAL FLATTEN( input => tx."outputs" ) elem
),
/*  Combine debits & credits                                                     */
all_movements AS (
    SELECT * FROM input_side
    UNION ALL
    SELECT * FROM output_side
),
/*  Net balance per (address , type)                                             */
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
highest_balance AS (
    SELECT
        "address",
        "type",
        ROUND("balance", 4) AS "balance"
    FROM balances
    QUALIFY ROW_NUMBER() OVER (ORDER BY "balance" DESC) = 1
),
lowest_balance AS (
    SELECT
        "address",
        "type",
        ROUND("balance", 4) AS "balance"
    FROM balances
    QUALIFY ROW_NUMBER() OVER (ORDER BY "balance" ASC) = 1
)
/*  Return the highest and lowest balances                                       */
SELECT * FROM highest_balance
UNION ALL
SELECT * FROM lowest_balance;