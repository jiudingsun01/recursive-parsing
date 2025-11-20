WITH tf AS (
    /* Load once all transfers of the requested token and cast value to NUMBER */
    SELECT
        LOWER("from_address")        AS from_addr,
        LOWER("to_address")          AS to_addr,
        TO_DECIMAL("value")          AS val
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0xa92a861fc11b99b24296af880011b47f9cafb5ab'
),
movements AS (
    /* Represent each transfer as +val to receiver and –val from sender */
    SELECT from_addr AS address, -val AS amount
    FROM tf
    WHERE from_addr IS NOT NULL

    UNION ALL

    SELECT to_addr   AS address,  val AS amount
    FROM tf
    WHERE to_addr IS NOT NULL
),
balances AS (
    /* Aggregate to get net balance per address */
    SELECT
        address,
        SUM(amount) AS balance
    FROM movements
    GROUP BY address
)
SELECT
    address,
    balance
FROM balances
WHERE balance > 0
ORDER BY balance ASC
LIMIT 3;