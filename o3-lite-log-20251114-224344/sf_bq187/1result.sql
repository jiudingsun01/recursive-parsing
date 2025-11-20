WITH "bnb_transfers" AS (
    SELECT
        LOWER("from_address") AS "from_address",
        LOWER("to_address") AS "to_address",
        TRY_TO_DECIMAL("value") AS "value"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") = '0xb8c77482e45f1f44de1745f52c74426c631bdd52'
      AND LOWER("from_address") <> '0x0000000000000000000000000000000000000000'
      AND LOWER("to_address") <> '0x0000000000000000000000000000000000000000'
),
"address_flows" AS (
    -- amounts received
    SELECT 
        "to_address"   AS "address",
        SUM("value")   AS "received",
        CAST(0 AS NUMBER) AS "sent"
    FROM "bnb_transfers"
    GROUP BY "to_address"
    
    UNION ALL
    
    -- amounts sent
    SELECT 
        "from_address" AS "address",
        CAST(0 AS NUMBER) AS "received",
        SUM("value")   AS "sent"
    FROM "bnb_transfers"
    GROUP BY "from_address"
),
"net_balances" AS (
    SELECT
        "address",
        SUM("received") - SUM("sent") AS "balance"
    FROM "address_flows"
    GROUP BY "address"
    HAVING SUM("received") - SUM("sent") <> 0
)
SELECT
    ROUND(SUM("balance") / 1e18, 4) AS "circulating_supply_bnb"
FROM "net_balances";