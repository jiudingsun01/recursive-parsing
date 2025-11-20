WITH transfers AS (
    SELECT
        LOWER("token_address") AS "token_address",
        LOWER("from_address")  AS "from_address",
        LOWER("to_address")    AS "to_address",
        TRY_TO_DECIMAL("value", 38, 0) AS "amount"
    FROM "ETHEREUM_BLOCKCHAIN"."ETHEREUM_BLOCKCHAIN"."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") = '0xb8c77482e45f1f44de1745f52c74426c631bdd52'  -- BNB contract
      AND LOWER("from_address") <> '0x0000000000000000000000000000000000000000'   -- exclude zero address
      AND LOWER("to_address")   <> '0x0000000000000000000000000000000000000000'   -- exclude zero address
      AND "value" IS NOT NULL
),
address_flows AS (
    -- incoming tokens
    SELECT
        "to_address"  AS "address",
        "amount"      AS "received",
        0             AS "sent"
    FROM transfers
    UNION ALL
    -- outgoing tokens
    SELECT
        "from_address" AS "address",
        0              AS "received",
        "amount"       AS "sent"
    FROM transfers
),
balances AS (
    SELECT
        "address",
        SUM("received") - SUM("sent") AS "balance"
    FROM address_flows
    GROUP BY "address"
    HAVING SUM("received") - SUM("sent") > 0        -- keep only non-zero balances
)
SELECT
    ROUND(SUM("balance") / 1e18, 4) AS "BNB_CIRCULATING_SUPPLY"
FROM balances;