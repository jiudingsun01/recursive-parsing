/* -----------------------------------------------------------
   Double–entry ledger for Bitcoin Cash transactions
   (credits = outputs, debits = –inputs)
   Period : 2014-03-01 00:00:00  ≤  block_timestamp < 2014-04-01 00:00:00
------------------------------------------------------------ */
WITH
tx_rows AS (      /* 1. every address movement, signed +/-   */
    /* credits (outputs) */
    SELECT
        o."type"                        AS addr_type,          -- script / address type
        f.value::STRING                 AS address,            -- individual address
        o."value"                       AS amount              -- positive (credit)
    FROM CRYPTO.CRYPTO_BITCOIN_CASH.OUTPUTS  o,
         LATERAL FLATTEN ( INPUT => o."addresses"::VARIANT ) f
    WHERE o."block_timestamp" >= 1393632000000000   -- 2014-03-01
      AND o."block_timestamp" <  1396310400000000   -- 2014-04-01

    UNION ALL

    /* debits (inputs)  */
    SELECT
        i."type"                        AS addr_type,
        f.value::STRING                 AS address,
       -i."value"                       AS amount              -- negative (debit)
    FROM CRYPTO.CRYPTO_BITCOIN_CASH.INPUTS   i,
         LATERAL FLATTEN ( INPUT => i."addresses"::VARIANT ) f
    WHERE i."block_timestamp" >= 1393632000000000   -- 2014-03-01
      AND i."block_timestamp" <  1396310400000000   -- 2014-04-01
),

addr_balance AS ( /* 2. final balance per address            */
    SELECT
        addr_type,
        address,
        SUM(amount)  AS final_balance
    FROM tx_rows
    GROUP BY addr_type, address
)

/* 3. maximum & minimum final balances per address type       */
SELECT
    addr_type                              AS "ADDRESS_TYPE",
    MAX(final_balance) ::NUMBER(38,4)      AS "MAX_FINAL_BALANCE",
    MIN(final_balance) ::NUMBER(38,4)      AS "MIN_FINAL_BALANCE"
FROM addr_balance
GROUP BY addr_type
ORDER BY addr_type;