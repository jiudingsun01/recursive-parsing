WITH relevant_transfers AS (   -- 1.  keep only transfers of the two BAT contracts and turn them into signed deltas
    SELECT
        LOWER("token_address")                       AS token_addr ,
        LOWER("to_address")                          AS address ,
        TRY_TO_NUMBER("value")                       AS amount
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") IN (
        '0x0d8775f648430679a709e98d2b0cb6250d2887ef0', -- current BAT
        '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'  -- previous BAT
    )

    UNION ALL

    SELECT
        LOWER("token_address")                       AS token_addr ,
        LOWER("from_address")                        AS address ,
        - TRY_TO_NUMBER("value")                     AS amount          -- negative for outgoing
    FROM CRYPTO.CRYPTO_ETHEREUM."TOKEN_TRANSFERS"
    WHERE LOWER("token_address") IN (
        '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
        '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
    )
), addr_token_balances AS (   -- 2.  aggregate to get net balance per address-token
    SELECT
        address ,
        token_addr ,
        SUM(amount) AS balance
    FROM relevant_transfers
    WHERE address <> '0x0000000000000000000000000000000000000000'
    GROUP BY
        address , token_addr
), pivoted AS (               -- 3.  pivot so that each address has both balances
    SELECT
        address ,
        COALESCE(MAX(CASE WHEN token_addr = '0x0d8775f648430679a709e98d2b0cb6250d2887ef0' THEN balance END),0) AS current_balance ,
        COALESCE(MAX(CASE WHEN token_addr = '0x1e15c05cbad367f044cbfbafda3d9a1510db5513' THEN balance END),0) AS previous_balance
    FROM addr_token_balances
    GROUP BY
        address
), diffs AS (                 -- 4.  compute absolute balance differences
    SELECT
        address ,
        current_balance ,
        previous_balance ,
        current_balance - previous_balance                       AS balance_difference ,
        ABS(current_balance - previous_balance)                  AS abs_difference
    FROM pivoted
)
SELECT
    address ,
    current_balance ,
    previous_balance ,
    balance_difference ,
    abs_difference
FROM diffs
WHERE abs_difference > 0
ORDER BY abs_difference DESC
LIMIT 6;