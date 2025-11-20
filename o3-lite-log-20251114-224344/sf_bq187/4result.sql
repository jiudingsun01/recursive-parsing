WITH "transfers" AS (
    SELECT
        LOWER("from_address") AS "from_address",
        LOWER("to_address")   AS "to_address",
        TO_DECIMAL("value")   AS "amount_raw"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") = '0xb8c77482e45f1f44de1745f52c74426c631bdd52'          -- BNB contract
      AND LOWER("from_address") <> '0x0000000000000000000000000000000000000000'           -- exclude zero address
      AND LOWER("to_address")   <> '0x0000000000000000000000000000000000000000'
),
"received" AS (
    SELECT
        "to_address"               AS "address",
        SUM("amount_raw")          AS "received_raw"
    FROM "transfers"
    GROUP BY "to_address"
),
"sent" AS (
    SELECT
        "from_address"             AS "address",
        SUM("amount_raw")          AS "sent_raw"
    FROM "transfers"
    GROUP BY "from_address"
),
"balances" AS (
    SELECT
        COALESCE(r."address", s."address")                               AS "address",
        COALESCE(r."received_raw", 0) - COALESCE(s."sent_raw", 0)        AS "balance_raw"
    FROM "received" r
    FULL OUTER JOIN "sent" s
        ON r."address" = s."address"
)
SELECT
    ROUND(SUM("balance_raw") / 1e18, 4)  AS "TOTAL_CIRCULATING_SUPPLY_BNB"
FROM "balances"
WHERE "balance_raw" <> 0;