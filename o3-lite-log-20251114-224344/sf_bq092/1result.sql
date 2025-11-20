WITH april_txns AS (   -- 1. keep only April-2023 Dash transactions
    SELECT *
    FROM "CRYPTO"."CRYPTO_DASH"."TRANSACTIONS"
    WHERE "block_timestamp_month" = '2023-04-01'
),

addr_movements AS (    -- 2. collect every (address,type,amount) movement; outputs = +value, inputs = –value
    /* credits: outputs */
    SELECT
        ARRAY_TO_STRING(OUTPUT_ELEM.value:"addresses", ',')      AS "address",
        OUTPUT_ELEM.value:"type"::TEXT                           AS "type",
        OUTPUT_ELEM.value:"value"::NUMBER                        AS "amount"
    FROM april_txns,
         LATERAL FLATTEN(input => april_txns."outputs") OUTPUT_ELEM

    UNION ALL

    /* debits: inputs (negated) */
    SELECT
        ARRAY_TO_STRING(INPUT_ELEM.value:"addresses", ',')       AS "address",
        INPUT_ELEM.value:"type"::TEXT                            AS "type",
        -1 * INPUT_ELEM.value:"value"::NUMBER                    AS "amount"
    FROM april_txns,
         LATERAL FLATTEN(input => april_txns."inputs") INPUT_ELEM
),

balances AS (          -- 3. net balance per (address,type)
    SELECT
        "address",
        "type",
        SUM("amount") AS "balance"
    FROM addr_movements
    WHERE "address" IS NOT NULL
    GROUP BY
        "address",
        "type"
)

-- 4. highest & lowest balances across all addresses
SELECT
    MAX("balance") AS "highest_balance",
    MIN("balance") AS "lowest_balance"
FROM balances;