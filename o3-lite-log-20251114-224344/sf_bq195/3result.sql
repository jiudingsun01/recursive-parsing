WITH
/* -----------------------------------------------------------------
   Aggregate each source separately first to minimize intermediate size
   ----------------------------------------------------------------- */

/* Incoming ETH (positive) */
to_vals AS (
    SELECT
        "to_address"                           AS address,
        SUM("value")                          AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "status" = 1
      AND ("call_type" IS NULL OR "call_type" = 'call')
      AND "block_timestamp" < 1630454400000000      -- before 2021-09-01
      AND "to_address" IS NOT NULL
    GROUP BY "to_address"
),

/* Outgoing ETH (negative) */
from_vals AS (
    SELECT
        "from_address"                         AS address,
        - SUM("value")                        AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "status" = 1
      AND ("call_type" IS NULL OR "call_type" = 'call')
      AND "block_timestamp" < 1630454400000000
      AND "from_address" IS NOT NULL
    GROUP BY "from_address"
),

/* Gas fees paid (negative) */
gas_fees AS (
    SELECT
        "from_address"                         AS address,
        - SUM("gas_price" * "gas")            AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TRANSACTIONS
    WHERE "receipt_status" = 1
      AND "block_timestamp" < 1630454400000000
      AND "from_address" IS NOT NULL
    GROUP BY "from_address"
),

/* Combine all deltas */
all_deltas AS (
    SELECT * FROM to_vals
    UNION ALL
    SELECT * FROM from_vals
    UNION ALL
    SELECT * FROM gas_fees
)

SELECT
    address,
    ROUND(SUM(delta), 4) AS balance
FROM all_deltas
GROUP BY address
ORDER BY balance DESC
LIMIT 10;