WITH
-- token transfers of the two contracts we are interested in
token_transfers AS (
    SELECT
        LOWER("token_address")   AS token_address,
        LOWER("from_address")    AS from_address,
        LOWER("to_address")      AS to_address,
        TO_NUMBER("value")       AS value
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
        '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',   -- previous token
        '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'    -- current  token
    )
),

-- convert each transfer into a signed delta (-value for sender, +value for receiver)
deltas AS (
    SELECT
        token_address,
        from_address AS addr,
        -value       AS delta
    FROM token_transfers
    
    UNION ALL
    
    SELECT
        token_address,
        to_address   AS addr,
        value        AS delta
    FROM token_transfers
),

-- aggregate balance per address for each token
balances AS (
    SELECT
        addr,
        SUM(CASE WHEN token_address = '0x0d8775f648430679a709e98d2b0cb6250d2887ef0' THEN delta ELSE 0 END) AS previous_balance,
        SUM(CASE WHEN token_address = '0x1e15c05cbad367f044cbfbafda3d9a1510db5513' THEN delta ELSE 0 END) AS current_balance
    FROM deltas
    GROUP BY addr
)

-- pick the six addresses with the largest absolute difference
SELECT
    addr                                   AS "ADDRESS",
    previous_balance                       AS "PREVIOUS_BALANCE",
    current_balance                        AS "CURRENT_BALANCE",
    ABS(current_balance - previous_balance) AS "ABS_DIFF"
FROM balances
WHERE addr <> '0x0000000000000000000000000000000000000000'
ORDER BY "ABS_DIFF" DESC
LIMIT 6;