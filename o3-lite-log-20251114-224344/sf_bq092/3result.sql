WITH txs AS (   -- All Dash transactions in April-2023
    SELECT *
    FROM "CRYPTO"."CRYPTO_DASH"."TRANSACTIONS"
    WHERE "block_timestamp_month" = '2023-04-01'
),

/*  Positive side of the ledger (credits) */
outs AS (
    SELECT
        array_to_string(f.value:"addresses"::array , ',') AS "address",
        f.value:"type"::string                            AS "type",
        f.value:"value"::number                           AS "amount"   -- positive
    FROM txs,
         LATERAL FLATTEN(input => txs."outputs") f
),

/*  Negative side of the ledger (debits) */
ins AS (
    SELECT
        array_to_string(f.value:"addresses"::array , ',') AS "address",
        f.value:"type"::string                            AS "type",
        -1 * COALESCE(                                    -- make inputs negative
                 f.value:"output_value"::number,
                 f.value:"value"::number,
                 0
             )                                            AS "amount"
    FROM txs,
         LATERAL FLATTEN(input => txs."inputs") f
),

/*  Net balance per (address , type) */
balances AS (
    SELECT
        "address",
        "type",
        SUM("amount") AS "balance"
    FROM (
        SELECT * FROM outs
        UNION ALL
        SELECT * FROM ins
    )
    GROUP BY "address", "type"
),

/*  Highest & lowest balances */
highest AS (
    SELECT "address", "type", "balance"
    FROM balances
    ORDER BY "balance" DESC
    LIMIT 1
),
lowest AS (
    SELECT "address", "type", "balance"
    FROM balances
    ORDER BY "balance" ASC
    LIMIT 1
)

/*  Final result */
SELECT 'HIGHEST' AS "balance_level", "address", "type", "balance"
FROM   highest
UNION ALL
SELECT 'LOWEST'  AS "balance_level", "address", "type", "balance"
FROM   lowest;