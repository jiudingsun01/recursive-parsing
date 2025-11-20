WITH
-- aggregate incoming transfers (+) for the token
incoming AS (
    SELECT
        LOWER("to_address") AS address,
        SUM(TRY_CAST("value" AS NUMBER(38,0))) AS amount
    FROM "CRYPTO"."CRYPTO_ETHEREUM"."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") = '0xa92a861fc11b99b24296af880011b47f9cafb5ab'
    GROUP BY LOWER("to_address")
),
-- aggregate outgoing transfers (–) for the token
outgoing AS (
    SELECT
        LOWER("from_address") AS address,
        -SUM(TRY_CAST("value" AS NUMBER(38,0))) AS amount
    FROM "CRYPTO"."CRYPTO_ETHEREUM"."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") = '0xa92a861fc11b99b24296af880011b47f9cafb5ab'
    GROUP BY LOWER("from_address")
),
-- combine and compute net balance
balances AS (
    SELECT address, SUM(amount) AS balance
    FROM (
        SELECT * FROM incoming
        UNION ALL
        SELECT * FROM outgoing
    )
    WHERE address IS NOT NULL
      AND address <> '0x0000000000000000000000000000000000000000'
    GROUP BY address
)
SELECT
    address,
    balance
FROM balances
WHERE balance > 0
ORDER BY balance ASC
LIMIT 3;