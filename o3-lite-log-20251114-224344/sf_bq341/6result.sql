WITH
-- all transfers of the given ERC-20 token
token_transfers AS (
    SELECT
        TRY_TO_DECIMAL("value")        AS amount,
        LOWER("from_address")          AS from_addr,
        LOWER("to_address")            AS to_addr
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0xa92a861fc11b99b24296af880011b47f9cafb5ab'
),

-- aggregate incoming amounts per address
incoming AS (
    SELECT
        to_addr                         AS address,
        SUM(amount)                     AS in_amount
    FROM token_transfers
    GROUP BY to_addr
),

-- aggregate outgoing amounts per address
outgoing AS (
    SELECT
        from_addr                       AS address,
        SUM(amount)                     AS out_amount
    FROM token_transfers
    GROUP BY from_addr
),

-- compute net balance (incoming − outgoing)
balances AS (
    SELECT
        COALESCE(i.address, o.address)                                  AS ethereum_address,
        COALESCE(i.in_amount, 0) - COALESCE(o.out_amount, 0)            AS balance
    FROM incoming i
    FULL OUTER JOIN outgoing o
        ON i.address = o.address
)

-- pick the three addresses with the smallest positive balances
SELECT
    ethereum_address
FROM balances
WHERE balance > 0
ORDER BY balance ASC
LIMIT 3;