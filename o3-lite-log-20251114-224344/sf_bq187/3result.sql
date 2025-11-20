WITH "BNB_TOKENS" AS (
    /* 1. Identify all ERC-20 contract addresses that use the symbol ‘BNB’                       */
    SELECT LOWER("address") AS "token_address"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKENS"
    WHERE UPPER("symbol") = 'BNB'
),
"BNB_TRANSFERS" AS (
    /* 2. All BNB transfers, excluding any that involve the zero address                         */
    SELECT
        LOWER("from_address") AS "from_address",
        LOWER("to_address")   AS "to_address",
        TRY_CAST("value" AS NUMBER(38,0)) AS "value_raw"          -- raw value in Wei-like units
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") IN (SELECT "token_address" FROM "BNB_TOKENS")
      AND LOWER("from_address") <> '0x0000000000000000000000000000000000000000'
      AND LOWER("to_address")   <> '0x0000000000000000000000000000000000000000'
),
"RECEIVED" AS (
    /* 3. Total BNB received by every (non-zero) address                                         */
    SELECT
        "to_address"                    AS "address",
        SUM("value_raw")                AS "received_raw"
    FROM "BNB_TRANSFERS"
    GROUP BY "to_address"
),
"SENT" AS (
    /* 4. Total BNB sent by every (non-zero) address                                             */
    SELECT
        "from_address"                  AS "address",
        SUM("value_raw")                AS "sent_raw"
    FROM "BNB_TRANSFERS"
    GROUP BY "from_address"
),
"ADDRESS_BALANCES" AS (
    /* 5. Net balance (received − sent) for every address                                        */
    SELECT
        COALESCE(r."address", s."address")                                   AS "address",
        COALESCE(r."received_raw", 0) - COALESCE(s."sent_raw", 0)            AS "balance_raw"
    FROM "RECEIVED" r
    FULL OUTER JOIN "SENT" s
        ON r."address" = s."address"
),
"NON_ZERO_BALANCES" AS (
    /* 6. Keep only positive balances for circulating-supply calculation                         */
    SELECT "balance_raw"
    FROM "ADDRESS_BALANCES"
    WHERE "balance_raw" > 0
)
SELECT
    /* 7. Circulating supply in human units (divide by 10^18)                                    */
    ROUND(SUM("balance_raw") / 1e18, 4) AS "circulating_supply_bnb"
FROM "NON_ZERO_BALANCES";