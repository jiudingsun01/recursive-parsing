WITH "bnb_tokens" AS (
    /* 1. Locate the ERC-20 contract address(es) for BNB */
    SELECT DISTINCT LOWER("address") AS "token_address"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TOKENS
    WHERE UPPER("symbol") = 'BNB'
),

"bnb_flows" AS (
    /* 2. Build signed token flows (+received, –sent), ignoring the zero address */
    SELECT
        LOWER("to_address")   AS "address",
        TRY_CAST("value" AS NUMBER(38,0)) / 1e18 AS "amount"          -- received
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TOKEN_TRANSFERS t
    JOIN "bnb_tokens" bt
      ON LOWER(t."token_address") = bt."token_address"
    WHERE LOWER("to_address") <> '0x0000000000000000000000000000000000000000'
    
    UNION ALL
    
    SELECT
        LOWER("from_address") AS "address",
        - TRY_CAST("value" AS NUMBER(38,0)) / 1e18 AS "amount"        -- sent
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TOKEN_TRANSFERS t
    JOIN "bnb_tokens" bt
      ON LOWER(t."token_address") = bt."token_address"
    WHERE LOWER("from_address") <> '0x0000000000000000000000000000000000000000'
),

"address_balances" AS (
    /* 3. Net every address’s balance */
    SELECT
        "address",
        SUM("amount") AS "balance"
    FROM "bnb_flows"
    GROUP BY "address"
    HAVING SUM("amount") <> 0          -- keep only non-zero balances
)

/* 4. Sum all positive balances to obtain circulating supply */
SELECT
    ROUND(SUM("balance"), 4) AS "total_circulating_supply"
FROM "address_balances";