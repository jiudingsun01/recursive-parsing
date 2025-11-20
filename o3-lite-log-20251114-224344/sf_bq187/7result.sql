WITH bnb_token AS (
    SELECT DISTINCT "address" AS token_address
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TOKENS
    WHERE UPPER("symbol") = 'BNB'
),
filtered_transfers AS (
    SELECT
        "from_address",
        "to_address",
        CAST("value" AS NUMBER(38,0)) AS value_raw
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TOKEN_TRANSFERS
    WHERE "token_address" IN (SELECT token_address FROM bnb_token)
      AND LOWER("from_address") <> '0x0000000000000000000000000000000000000000'
      AND LOWER("to_address") <> '0x0000000000000000000000000000000000000000'
),
address_flows AS (
    SELECT
        "to_address"   AS address,
        value_raw      AS amount
    FROM filtered_transfers
    UNION ALL
    SELECT
        "from_address" AS address,
        -value_raw     AS amount
    FROM filtered_transfers
),
balances AS (
    SELECT
        address,
        SUM(amount) AS balance_raw
    FROM address_flows
    GROUP BY address
    HAVING SUM(amount) <> 0
)
SELECT
    ROUND(SUM(balance_raw) / 1000000000000000000.0, 4) AS circulating_supply_bnb
FROM balances;