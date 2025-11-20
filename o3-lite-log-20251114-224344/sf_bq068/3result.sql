WITH
-- 1.  Credits (outputs) : positive amounts
btc_cash_outputs AS (
    SELECT
        o."type"                            AS address_type,
        f.value::string                     AS address,
        o."value"                           AS amount   -- credit
    FROM CRYPTO.CRYPTO_BITCOIN_CASH."OUTPUTS" o
    CROSS JOIN LATERAL FLATTEN( input => PARSE_JSON(o."addresses") ) f
    WHERE o."block_timestamp" >= 1393632000000000      -- 2014-03-01 00:00:00 UTC
      AND o."block_timestamp" <  1396310400000000      -- 2014-04-01 00:00:00 UTC
),

-- 2.  Debits (inputs) : negative amounts
btc_cash_inputs AS (
    SELECT
        i."type"                            AS address_type,
        f.value::string                     AS address,
        - i."value"                         AS amount   -- debit (negative)
    FROM CRYPTO.CRYPTO_BITCOIN_CASH."INPUTS" i
    CROSS JOIN LATERAL FLATTEN( input => PARSE_JSON(i."addresses") ) f
    WHERE i."block_timestamp" >= 1393632000000000      -- 2014-03-01 00:00:00 UTC
      AND i."block_timestamp" <  1396310400000000      -- 2014-04-01 00:00:00 UTC
),

-- 3.  Combine debits and credits
all_entries AS (
    SELECT * FROM btc_cash_outputs
    UNION ALL
    SELECT * FROM btc_cash_inputs
),

-- 4.  Final balance per (address_type , address)
balances_per_address AS (
    SELECT
        address_type,
        address,
        SUM(amount) AS final_balance
    FROM all_entries
    GROUP BY address_type, address
)

-- 5.  Maximum and minimum balance per address_type
SELECT
    address_type,
    MAX(final_balance) AS max_final_balance,
    MIN(final_balance) AS min_final_balance
FROM balances_per_address
GROUP BY address_type
ORDER BY address_type;