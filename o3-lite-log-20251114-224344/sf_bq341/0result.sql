WITH token_transfers AS (
    SELECT
        LOWER("from_address") AS "from_addr",
        LOWER("to_address")   AS "to_addr",
        TRY_TO_DECIMAL("value") AS "value"
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0xa92a861fc11b99b24296af880011b47f9cafb5ab'
),

movement AS (
    -- outgoing (negative) amounts
    SELECT
        "from_addr" AS "address",
        - "value"   AS "amount"
    FROM token_transfers
    WHERE "from_addr" IS NOT NULL

    UNION ALL

    -- incoming (positive) amounts
    SELECT
        "to_addr"  AS "address",
        "value"    AS "amount"
    FROM token_transfers
    WHERE "to_addr" IS NOT NULL
),

balances AS (
    SELECT
        "address",
        SUM("amount") AS "balance"
    FROM movement
    GROUP BY "address"
)

SELECT
    "address",
    "balance"
FROM balances
WHERE "balance" > 0
ORDER BY "balance" ASC
LIMIT 3;