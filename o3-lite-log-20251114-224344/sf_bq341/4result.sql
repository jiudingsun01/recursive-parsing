WITH transfers AS (
    /* Treat every transfer as +value for receiver, -value for sender */
    SELECT
        LOWER("from_address") AS address,
        -TRY_CAST("value" AS DECIMAL(38,0)) AS amount
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0xa92a861fc11b99b24296af880011b47f9cafb5ab'
    
    UNION ALL
    
    SELECT
        LOWER("to_address") AS address,
        TRY_CAST("value" AS DECIMAL(38,0)) AS amount
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0xa92a861fc11b99b24296af880011b47f9cafb5ab'
), balances AS (
    /* Aggregate net balance per address */
    SELECT
        address,
        SUM(amount) AS balance
    FROM transfers
    GROUP BY address
)
SELECT
    address,
    balance
FROM balances
WHERE balance > 0            -- keep only addresses with positive balances
ORDER BY balance ASC          -- smallest positive balances first
LIMIT 3;