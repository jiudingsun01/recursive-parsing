WITH token_transfers_filtered AS (
    /* gather all movements for the two contracts, sign amounts (+ for in, – for out) */
    SELECT
        LOWER("from_address") AS address,
        -TRY_TO_NUMBER("value")                AS amount,
        LOWER("token_address")                 AS token_address
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") IN (
          '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',   -- “previous” token
          '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'    -- “current”  token
    )

    UNION ALL

    SELECT
        LOWER("to_address")   AS address,
        TRY_TO_NUMBER("value") AS amount,
        LOWER("token_address") AS token_address
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") IN (
          '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
          '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
    )
),

/* compute per-address balances for each of the two tokens */
balances AS (
    SELECT
        address,
        SUM(CASE
                WHEN token_address = '0x0d8775f648430679a709e98d2b0cb6250d2887ef0'
                THEN amount ELSE 0 END) AS balance_prev,
        SUM(CASE
                WHEN token_address = '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
                THEN amount ELSE 0 END) AS balance_curr
    FROM token_transfers_filtered
    GROUP BY address
),

/* absolute difference between the two balances */
diffs AS (
    SELECT
        address,
        balance_prev,
        balance_curr,
        ABS(balance_curr - balance_prev) AS balance_difference
    FROM balances
    WHERE address <> '0x0000000000000000000000000000000000000000'
)

/* six addresses with the largest absolute differences */
SELECT
    address,
    balance_prev,
    balance_curr,
    balance_difference
FROM diffs
ORDER BY balance_difference DESC
LIMIT 6;