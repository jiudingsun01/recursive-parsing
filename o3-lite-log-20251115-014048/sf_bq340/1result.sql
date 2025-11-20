-- 1. Get all transfers for the two token contracts in question
WITH relevant_transfers AS (
    SELECT
        LOWER("token_address")        AS token_address,
        LOWER("from_address")         AS from_address,
        LOWER("to_address")           AS to_address,
        TRY_TO_NUMBER("value")        AS value
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") IN (
        '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',   -- token A
        '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'    -- token B
    )
),

-- 2. Turn each transfer into +value for receiver and –value for sender
addr_flow AS (
    SELECT token_address,
           to_address   AS address,
           value        AS delta
    FROM   relevant_transfers
    WHERE  to_address IS NOT NULL

    UNION ALL

    SELECT token_address,
           from_address AS address,
           -value       AS delta
    FROM   relevant_transfers
    WHERE  from_address IS NOT NULL
),

-- 3. Aggregate to current balance per (address, token)
addr_balances AS (
    SELECT
        token_address,
        address,
        SUM(delta) AS balance
    FROM addr_flow
    GROUP BY token_address, address
),

-- 4. Put the two token balances side-by-side for every address
pivot_balances AS (
    SELECT
        address,
        COALESCE(MAX(CASE WHEN token_address = '0x0d8775f648430679a709e98d2b0cb6250d2887ef0' THEN balance END), 0) AS prev_balance,
        COALESCE(MAX(CASE WHEN token_address = '0x1e15c05cbad367f044cbfbafda3d9a1510db5513' THEN balance END), 0) AS curr_balance
    FROM addr_balances
    GROUP BY address
),

-- 5. Calculate absolute difference between the two balances
diffs AS (
    SELECT
        address,
        prev_balance,
        curr_balance,
        ABS(prev_balance - curr_balance) AS balance_diff
    FROM pivot_balances
    WHERE address <> '0x0000000000000000000000000000000000000000'   -- exclude burn / zero address
)

-- 6. Return the six addresses with the largest absolute differences
SELECT
    address,
    balance_diff
FROM diffs
ORDER BY balance_diff DESC
LIMIT 6;