/*------------------------------------------------------------
  Double–entry view of Bitcoin Cash activity (2014-03-01 → 2014-04-01)

  1.  Treat OUTPUTS as credits  ( + value )
  2.  Treat INPUTS  as debits   ( – value )
  3.  Flatten the “addresses” array so each individual address
      obtains its own credit/debit entry.
  4.  Aggregate to a final balance per (type, address).
  5.  For every address type, return the maximum & minimum
      of those final balances.
-------------------------------------------------------------*/
WITH tx_entries AS (          -- step-1 & step-2
    /* credits (outputs) */
    SELECT
        "type",
        CAST("value" AS NUMBER)                     AS amt,
        addr.value::STRING                         AS address
    FROM CRYPTO.CRYPTO_BITCOIN_CASH."OUTPUTS",
         LATERAL FLATTEN( INPUT => PARSE_JSON("addresses") ) AS addr
    WHERE "block_timestamp" >= 1393632000000000      -- 2014-03-01 00:00:00
      AND "block_timestamp" <  1396310400000000      -- 2014-04-01 00:00:00

    UNION ALL

    /* debits (inputs) */
    SELECT
        "type",
        - CAST("value" AS NUMBER)                    AS amt,   -- negate
        addr.value::STRING                          AS address
    FROM CRYPTO.CRYPTO_BITCOIN_CASH."INPUTS",
         LATERAL FLATTEN( INPUT => PARSE_JSON("addresses") ) AS addr
    WHERE "block_timestamp" >= 1393632000000000
      AND "block_timestamp" <  1396310400000000
),
address_balances AS (        -- step-3 & step-4
    SELECT
        "type",
        address,
        SUM(amt) AS final_balance
    FROM tx_entries
    GROUP BY "type", address
)
SELECT                      -- step-5
    "type"                             AS address_type,
    MAX(final_balance)                 AS max_final_balance,
    MIN(final_balance)                 AS min_final_balance
FROM address_balances
GROUP BY "type"
ORDER BY "type";