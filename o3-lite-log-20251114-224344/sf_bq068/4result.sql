/* -------------------------------------------------------------
   Maximum & minimum FINAL balances per address *type* for all
   Bitcoin Cash transactions that happened between 
   2014-03-01 00:00:00 UTC (inclusive) and 2014-04-01 00:00:00 UTC (exclusive).

   Double–entry logic:
     • Outputs  -> credit  ( +value )
     • Inputs   -> debit   ( –value )
-----------------------------------------------------------------*/
WITH credits_debits AS (       -- 1. collect all value movements in the period
    /* + outputs (credits) */
    SELECT
        "type",                       -- address type (pubkeyhash, scripthash …)
        "addresses"  AS addr_var,     -- VARIANT array with 1+ addresses
        TO_DECIMAL("value",38,9) AS amount          -- positive
    FROM CRYPTO.CRYPTO_BITCOIN_CASH."OUTPUTS"
    WHERE TO_TIMESTAMP_NTZ("block_timestamp"/1000000) >= '2014-03-01'
      AND TO_TIMESTAMP_NTZ("block_timestamp"/1000000) <  '2014-04-01'
    
    UNION ALL
    
    /* – inputs (debits) */
    SELECT
        "type",
        "addresses"  AS addr_var,
        - TO_DECIMAL("value",38,9)    -- negative
    FROM CRYPTO.CRYPTO_BITCOIN_CASH."INPUTS"
    WHERE TO_TIMESTAMP_NTZ("block_timestamp"/1000000) >= '2014-03-01'
      AND TO_TIMESTAMP_NTZ("block_timestamp"/1000000) <  '2014-04-01'
),
address_balances AS (           -- 2. final balance per individual address
    SELECT
        cd."type",
        f.value::STRING                        AS address,
        SUM(cd.amount)        AS final_balance
    FROM credits_debits cd,
         LATERAL FLATTEN(input => cd.addr_var) f   -- one row per address appearing
    GROUP BY
        cd."type",
        f.value::STRING
)
-- 3. maximum & minimum final balances per address type
SELECT
    "type",
    TO_DECIMAL(MAX(final_balance), 38, 4) AS max_final_balance,
    TO_DECIMAL(MIN(final_balance), 38, 4) AS min_final_balance
FROM address_balances
GROUP BY "type"
ORDER BY "type";