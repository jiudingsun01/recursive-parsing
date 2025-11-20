/*  Top 10 Ethereum addresses by balance (value transfers − outgoing value − gas fees)
    considering only successful transactions / traces with call_type = NULL or 'call',
    before 2021-09-01 (timestamp 1630454400000000 µs)                                  */

WITH
/* ---------------------------------------------------------------------- */
/* 1. Net value transfers from traces ( +value to receiver , −value from sender ) */
trace_deltas AS (
    SELECT
        "to_address"   AS address,
        SUM("value")   AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "status" = 1
      AND ("call_type" IS NULL OR "call_type" = 'call')
      AND "block_timestamp" < 1630454400000000          -- 2021-09-01
      AND "to_address" IS NOT NULL
    GROUP BY "to_address"

    UNION ALL

    SELECT
        "from_address" AS address,
        -SUM("value")  AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "status" = 1
      AND ("call_type" IS NULL OR "call_type" = 'call')
      AND "block_timestamp" < 1630454400000000
      AND "from_address" IS NOT NULL
    GROUP BY "from_address"
),

/* ---------------------------------------------------------------------- */
/* 2. Gas fees paid (deducted from sender balances) */
gas_deltas AS (
    SELECT
        "from_address"                       AS address,
        -SUM("gas" * "gas_price")            AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TRANSACTIONS
    WHERE "receipt_status" = 1
      AND "block_timestamp" < 1630454400000000
      AND "from_address" IS NOT NULL
    GROUP BY "from_address"
),

/* ---------------------------------------------------------------------- */
/* 3. Aggregate all deltas to get final balances                         */
all_deltas AS (
    SELECT address, delta FROM trace_deltas
    UNION ALL
    SELECT address, delta FROM gas_deltas
),

balances AS (
    SELECT
        address,
        SUM(delta) AS balance
    FROM all_deltas
    GROUP BY address
)

/* ---------------------------------------------------------------------- */
/* 4. Top 10 addresses by balance                                        */
SELECT
    address,
    ROUND(balance, 4) AS balance
FROM balances
ORDER BY balance DESC
LIMIT 10;