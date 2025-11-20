WITH
-- Net balance per address for the “previous” token (0x0d8775f648430679a709e98d2b0cb6250d2887ef0)
prev_transfers AS (
    SELECT
        LOWER("to_address")   AS address,
        TRY_TO_DECIMAL("value")        AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0x0d8775f648430679a709e98d2b0cb6250d2887ef0'
    
    UNION ALL
    
    SELECT
        LOWER("from_address") AS address,
        -TRY_TO_DECIMAL("value")       AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0x0d8775f648430679a709e98d2b0cb6250d2887ef0'
),
prev_balances AS (
    SELECT
        address,
        SUM(delta) AS prev_balance
    FROM prev_transfers
    GROUP BY address
),

-- Net balance per address for the “current” token (0x1e15c05cbad367f044cbfbafda3d9a1510db5513)
curr_transfers AS (
    SELECT
        LOWER("to_address")   AS address,
        TRY_TO_DECIMAL("value")        AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
    
    UNION ALL
    
    SELECT
        LOWER("from_address") AS address,
        -TRY_TO_DECIMAL("value")       AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") = '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
),
curr_balances AS (
    SELECT
        address,
        SUM(delta) AS curr_balance
    FROM curr_transfers
    GROUP BY address
),

-- Combine the two balance snapshots and compute absolute differences
combined AS (
    SELECT
        COALESCE(p.address, c.address)                         AS address,
        COALESCE(p.prev_balance, 0)                            AS prev_balance,
        COALESCE(c.curr_balance, 0)                            AS curr_balance,
        ABS(COALESCE(c.curr_balance, 0) - COALESCE(p.prev_balance, 0)) AS balance_diff
    FROM prev_balances p
    FULL OUTER JOIN curr_balances c
        ON p.address = c.address
)

-- Select the six addresses with the largest absolute balance differences
SELECT
    address
FROM combined
WHERE address <> '0x0000000000000000000000000000000000000000'
ORDER BY balance_diff DESC
LIMIT 6;