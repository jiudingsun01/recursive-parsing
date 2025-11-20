WITH
/* 1. Successful traces that represent normal value transfers
      (call_type IS NULL OR 'call') before 2021-09-01                  */
filtered_traces AS (
    SELECT
        LOWER("from_address") AS from_addr,
        LOWER("to_address")   AS to_addr,
        "value"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRACES"
    WHERE "status" = 1
      AND ("call_type" IS NULL OR "call_type" = 'call')
      AND "block_timestamp" < 1630454400000000      -- 2021-09-01 00:00:00 UTC (µs)
),

/* 2. Aggregate outgoing value (negative) */
outgoing_value AS (
    SELECT
        from_addr AS address,
        -SUM("value") AS balance_change
    FROM filtered_traces
    WHERE from_addr IS NOT NULL
    GROUP BY from_addr
),

/* 3. Aggregate incoming value (positive) */
incoming_value AS (
    SELECT
        to_addr AS address,
        SUM("value") AS balance_change
    FROM filtered_traces
    WHERE to_addr IS NOT NULL
    GROUP BY to_addr
),

/* 4. Gas-fee debits from successful transactions
      (miner credits already captured via reward traces)              */
gas_fees AS (
    SELECT
        LOWER("from_address") AS address,
        -SUM("gas" * "gas_price") AS balance_change
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS"
    WHERE "receipt_status" = 1
      AND "block_timestamp" < 1630454400000000
    GROUP BY LOWER("from_address")
),

/* 5. Combine all balance changes */
all_changes AS (
    SELECT * FROM outgoing_value
    UNION ALL
    SELECT * FROM incoming_value
    UNION ALL
    SELECT * FROM gas_fees
)

/* 6. Final balances and top-10 addresses */
SELECT
    address,
    ROUND(SUM(balance_change), 4) AS balance
FROM all_changes
WHERE address IS NOT NULL
  AND address <> '0x0000000000000000000000000000000000000000'
GROUP BY address
ORDER BY balance DESC
LIMIT 10;