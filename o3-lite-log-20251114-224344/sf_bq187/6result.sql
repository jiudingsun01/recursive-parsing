WITH bnb_transfers AS (
    SELECT
        LOWER("from_address")                    AS "from_addr",
        LOWER("to_address")                      AS "to_addr",
        CAST("value" AS NUMBER)                  AS "val"
    FROM "ETHEREUM_BLOCKCHAIN"."ETHEREUM_BLOCKCHAIN"."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") = '0xb8c77482e45f1f44de1745f52c74426c631bdd52'
      AND LOWER("from_address") <> '0x0000000000000000000000000000000000000000'
      AND LOWER("to_address")   <> '0x0000000000000000000000000000000000000000'
),
address_movements AS (
    /* Positive amounts for incoming transfers, negative for outgoing */
    SELECT "to_addr"   AS "addr",  "val"         AS "amount" FROM bnb_transfers
    UNION ALL
    SELECT "from_addr" AS "addr", -("val")       AS "amount" FROM bnb_transfers
),
address_balances AS (
    SELECT
        "addr",
        SUM("amount") AS "balance_wei"
    FROM address_movements
    GROUP BY "addr"
    HAVING SUM("amount") <> 0
)
SELECT
    ROUND(SUM("balance_wei") / 1e18, 4) AS "BNB_CIRCULATING_SUPPLY"
FROM address_balances;