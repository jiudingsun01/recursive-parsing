/* Top-10 Ethereum addresses by balance (value transfers ± gas fees)
   before 1-Sep-2021.  Aggregate at source to shrink intermediate data. */
WITH
/* ---------- 1) Successful traces (external + internal) ------------ */
traces_out AS (       -- debits
    SELECT
        "from_address"          AS address,
        SUM(-"value")           AS delta_val
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "status" = 1
      AND ("call_type" IS NULL OR LOWER("call_type") = 'call')
      AND "block_timestamp" < 1630454400000000          -- 2021-09-01 00:00:00 UTC (µs)
      AND "from_address" IS NOT NULL
    GROUP BY "from_address"
),
traces_in AS (        -- credits
    SELECT
        "to_address"            AS address,
        SUM("value")            AS delta_val
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "status" = 1
      AND ("call_type" IS NULL OR LOWER("call_type") = 'call')
      AND "block_timestamp" < 1630454400000000
      AND "to_address" IS NOT NULL
    GROUP BY "to_address"
),
/* ---------- 2) Gas fees (only once per tx, debited from sender) --- */
gas_fees AS (
    SELECT
        "from_address"                              AS address,
        SUM(-"gas" * "gas_price")                  AS delta_val
    FROM CRYPTO.CRYPTO_ETHEREUM.TRANSACTIONS
    WHERE "receipt_status" = 1
      AND "block_timestamp" < 1630454400000000
      AND "from_address" IS NOT NULL
    GROUP BY "from_address"
),
/* ---------- 3) Combine all partial balances ----------------------- */
combined AS (
    SELECT * FROM traces_out
    UNION ALL
    SELECT * FROM traces_in
    UNION ALL
    SELECT * FROM gas_fees
)
/* ---------- 4) Final balance & ranking ---------------------------- */
SELECT
    address,
    TO_DECIMAL(SUM(delta_val), 38, 4) AS balance
FROM combined
WHERE address IS NOT NULL
GROUP BY address
ORDER BY balance DESC
LIMIT 10;