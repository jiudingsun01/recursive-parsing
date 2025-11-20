WITH signed_entries AS (
    /* 1.  Gather all debits (-value) from INPUTS within the period            */
    SELECT
        "type",
        -1 * "value"               AS signed_value
    FROM CRYPTO.CRYPTO_BITCOIN_CASH.INPUTS
    WHERE "block_timestamp" >= 1393632000000000   -- 2014-03-01 00:00:00 UTC
      AND "block_timestamp" <  1396310400000000   -- 2014-04-01 00:00:00 UTC

    UNION ALL

    /* 2.  Gather all credits (+value) from OUTPUTS within the same period     */
    SELECT
        "type",
        "value"                    AS signed_value
    FROM CRYPTO.CRYPTO_BITCOIN_CASH.OUTPUTS
    WHERE "block_timestamp" >= 1393632000000000
      AND "block_timestamp" <  1396310400000000
),

/* 3.  Calculate the final balance for each address type                       */
balances AS (
    SELECT
        "type",
        SUM(signed_value) AS final_balance
    FROM signed_entries
    GROUP BY "type"
)

/* 4.  Return each type’s balance along with the overall maximum & minimum     */
SELECT
    "type",
    final_balance,
    MIN(final_balance) OVER () AS minimum_balance_overall,
    MAX(final_balance) OVER () AS maximum_balance_overall
FROM balances;