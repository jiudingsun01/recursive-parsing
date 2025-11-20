WITH relevant_transfers AS (              -- keep only transfers of the two requested tokens
    SELECT
        LOWER("token_address")  AS token_addr,
        LOWER("from_address")   AS wallet,        -- sender lost this amount
        TRY_TO_NUMBER("value")  AS amount
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
            '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
            '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
        )

    UNION ALL                              -- receiver gained the same amount
    SELECT
        LOWER("token_address")  AS token_addr,
        LOWER("to_address")     AS wallet,
        TRY_TO_NUMBER("value")  AS amount
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
            '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
            '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
        )
),

largest_change_per_wallet AS (             -- biggest single-transfer change per wallet
    SELECT
        wallet                                   AS address,
        MAX(amount)      AS largest_abs_change   -- amounts are positive in both legs, so MAX = |Δ|
    FROM relevant_transfers
    WHERE wallet <> '0x0000000000000000000000000000000000000000'
    GROUP BY wallet
)

SELECT
    address,
    largest_abs_change
FROM largest_change_per_wallet
ORDER BY largest_abs_change DESC
LIMIT 6;