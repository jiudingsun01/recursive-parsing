WITH entries AS (
    /* credits : outputs ( + ) */
    SELECT
        o."type"                                                    AS address_type ,
        fl.value::STRING                                            AS address ,
        CAST(o."value" AS FLOAT)                                    AS amount      -- credit
    FROM CRYPTO.CRYPTO_BITCOIN_CASH."OUTPUTS" o ,
         LATERAL FLATTEN ( INPUT => o."addresses" ) fl
    WHERE TO_TIMESTAMP( o."block_timestamp" / 1000000 ) >= '2014-03-01'
      AND TO_TIMESTAMP( o."block_timestamp" / 1000000 ) <  '2014-04-01'

    UNION ALL

    /* debits : inputs ( – ) */
    SELECT
        i."type"                                                    AS address_type ,
        fl.value::STRING                                            AS address ,
        - CAST(i."value" AS FLOAT)                                  AS amount      -- debit
    FROM CRYPTO.CRYPTO_BITCOIN_CASH."INPUTS" i ,
         LATERAL FLATTEN ( INPUT => i."addresses" ) fl
    WHERE TO_TIMESTAMP( i."block_timestamp" / 1000000 ) >= '2014-03-01'
      AND TO_TIMESTAMP( i."block_timestamp" / 1000000 ) <  '2014-04-01'
),
address_balances AS (
    /* net (final) balance per individual address */
    SELECT
        address_type ,
        address ,
        SUM(amount)                         AS balance
    FROM entries
    GROUP BY address_type , address
)
SELECT
    address_type                                    AS "address_type" ,
    ROUND( MAX(balance) , 4 )                      AS "max_final_balance" ,
    ROUND( MIN(balance) , 4 )                      AS "min_final_balance"
FROM address_balances
GROUP BY address_type
ORDER BY address_type;