WITH
/* --------------------------------------------------------------------------- */
/* 0. Cut-off timestamp (2021-09-01 00:00:00 UTC, expressed in micro-seconds)   */
cutoff AS (
    SELECT 1630454400000000 AS ts
),

/* --------------------------------------------------------------------------- */
/* 1. Keep only successful traces whose call_type is NULL or 'call'            */
filtered_traces AS (
    SELECT
        "transaction_hash",
        "from_address",
        "to_address",
        "value"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES t
    JOIN cutoff c
      ON t."block_timestamp" < c.ts
    WHERE t."status" = 1
      AND ( t."call_type" IS NULL OR LOWER(t."call_type") = 'call' )
),

/* --------------------------------------------------------------------------- */
/* 2. Aggregate net value transfer per address (credits − debits)              */
trace_balances AS (
    /* debits (sender) */
    SELECT
        "from_address"          AS address ,
        -SUM("value")           AS balance_wei
    FROM filtered_traces
    WHERE "from_address" IS NOT NULL
    GROUP BY "from_address"

    UNION ALL

    /* credits (receiver) */
    SELECT
        "to_address"            AS address ,
        SUM("value")            AS balance_wei
    FROM filtered_traces
    WHERE "to_address" IS NOT NULL
    GROUP BY "to_address"
),

/* --------------------------------------------------------------------------- */
/* 3. Transaction hashes present in the kept traces (for gas-fee matching)     */
valid_tx_hashes AS (
    SELECT DISTINCT "transaction_hash" AS tx_hash
    FROM filtered_traces
),

/* --------------------------------------------------------------------------- */
/* 4. Aggregate gas fees (paid by the sender)                                  */
gas_fee_balances AS (
    SELECT
        t."from_address"                        AS address ,
        -SUM(t."gas_price" * t."gas")           AS balance_wei
    FROM CRYPTO.CRYPTO_ETHEREUM.TRANSACTIONS t
    JOIN cutoff c
      ON t."block_timestamp" < c.ts
    JOIN valid_tx_hashes v
      ON t."hash" = v.tx_hash
    WHERE t."receipt_status" = 1
      AND t."from_address" IS NOT NULL
    GROUP BY t."from_address"
),

/* --------------------------------------------------------------------------- */
/* 5. Combine value transfers and gas fees, then sum per address               */
combined_balances AS (
    SELECT address , SUM(balance_wei) AS balance_wei
    FROM (
            SELECT * FROM trace_balances
            UNION ALL
            SELECT * FROM gas_fee_balances
         )
    GROUP BY address
)

/* --------------------------------------------------------------------------- */
/* 6. Top-10 Ethereum addresses by balance (before 2021-09-01)                 */
SELECT
    address,
    ROUND(balance_wei , 4) AS balance_wei
FROM combined_balances
ORDER BY balance_wei DESC
LIMIT 10;