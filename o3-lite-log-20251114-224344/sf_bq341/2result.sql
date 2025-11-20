WITH token_transfers AS (
    -- incoming amounts
    SELECT 
        LOWER("to_address")   AS address,
        TRY_CAST("value" AS NUMBER(38,0)) AS amount_in,
        0                     AS amount_out
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0xa92a861fc11b99b24296af880011b47f9cafb5ab'

    UNION ALL

    -- outgoing amounts
    SELECT 
        LOWER("from_address") AS address,
        0                     AS amount_in,
        TRY_CAST("value" AS NUMBER(38,0)) AS amount_out
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0xa92a861fc11b99b24296af880011b47f9cafb5ab'
)

SELECT 
    address,
    SUM(amount_in - amount_out) AS balance
FROM token_transfers
GROUP BY address
HAVING SUM(amount_in - amount_out) > 0                -- keep only positive balances
ORDER BY balance ASC                                  -- smallest positive balances first
LIMIT 3;                                              -- top 3 addresses