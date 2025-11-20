WITH trace_base AS (   /* One pass over TRACES with early filters              */
    SELECT
        "from_address",
        "to_address",
        CAST("value" AS NUMBER(38,0)) AS value
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "status" = 1
      AND ("call_type" IS NULL OR "call_type" = 'call')
      AND "block_timestamp" < 1630454400000000      -- 2021-09-01 00:00:00 UTC
      AND CAST("value" AS NUMBER(38,0)) <> 0        -- ignore zero-value rows
),

/* Aggregate value movements (inflow / outflow) ---------------------------*/
trace_agg AS (
    SELECT
        addr                                          AS address,
        SUM(val_change)                               AS change
    FROM (
        /* outflow */
        SELECT
            "from_address"           AS addr,
            -SUM(value)              AS val_change
        FROM trace_base
        WHERE "from_address" IS NOT NULL
        GROUP BY "from_address"

        UNION ALL

        /* inflow */
        SELECT
            "to_address"             AS addr,
            SUM(value)               AS val_change
        FROM trace_base
        WHERE "to_address" IS NOT NULL
        GROUP BY "to_address"
    )
    GROUP BY addr
),

/* Aggregate gas fees (always paid by the tx sender) ----------------------*/
gas_agg AS (
    SELECT
        "from_address"                                   AS address,
        -SUM(
            CAST("gas_price" AS NUMBER(38,0))
            * CAST("gas"       AS NUMBER(38,0))
        )                                                AS change
    FROM CRYPTO.CRYPTO_ETHEREUM.TRANSACTIONS
    WHERE "receipt_status" = 1
      AND "block_timestamp" < 1630454400000000
      AND "from_address" IS NOT NULL
      AND "gas_price" > 0     -- skip zero-fee txs
      AND "gas"       > 0
    GROUP BY "from_address"
),

/* Combine value changes and gas costs ------------------------------------*/
combined AS (
    SELECT * FROM trace_agg
    UNION ALL
    SELECT * FROM gas_agg
)

/* Final balances & top-10 addresses --------------------------------------*/
SELECT
    address,
    SUM(change) AS balance_wei
FROM combined
GROUP BY address
ORDER BY balance_wei DESC
LIMIT 10;