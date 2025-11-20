WITH relevant_transfers AS (
    SELECT
        LOWER("token_address")      AS token_address,
        LOWER("from_address")       AS from_address,
        LOWER("to_address")         AS to_address,
        TRY_CAST("value" AS NUMBER(38,0)) AS value
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") IN (
        '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',   -- previous token
        '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'    -- current  token
    )
),

-- Convert transfers to balance deltas (+value for receiver, -value for sender)
deltas AS (
    SELECT token_address,
           to_address   AS address,
           value        AS delta
    FROM   relevant_transfers

    UNION ALL

    SELECT token_address,
           from_address AS address,
           -value       AS delta
    FROM   relevant_transfers
),

-- Aggregate to get net balance per token per address
token_balances AS (
    SELECT
        token_address,
        LOWER(address)                      AS address,
        SUM(delta)                          AS balance
    FROM   deltas
    WHERE  address <> '0x0000000000000000000000000000000000000000'   -- exclude burn address
    GROUP BY token_address, address
),

-- Pivot the two token balances side-by-side
pivoted AS (
    SELECT
        address,
        COALESCE(MAX(CASE WHEN token_address = '0x0d8775f648430679a709e98d2b0cb6250d2887ef0' 
                          THEN balance END), 0) AS previous_balance,
        COALESCE(MAX(CASE WHEN token_address = '0x1e15c05cbad367f044cbfbafda3d9a1510db5513' 
                          THEN balance END), 0) AS current_balance
    FROM token_balances
    GROUP BY address
),

-- Compute absolute difference
diffs AS (
    SELECT
        address,
        previous_balance,
        current_balance,
        ABS(previous_balance - current_balance) AS balance_difference
    FROM pivoted
)

-- Top 6 addresses with largest absolute difference
SELECT
    address,
    previous_balance,
    current_balance,
    balance_difference
FROM diffs
ORDER BY balance_difference DESC
LIMIT 6;