WITH deltas AS (   /* every movement of the two required tokens expressed as +/- value per address */
    SELECT
        "block_timestamp",
        LOWER("token_address")         AS token_address,
        LOWER("from_address")          AS address,
        -TRY_TO_NUMBER("value")        AS delta               -- tokens sent
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
            '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',   -- BAT
            '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'    -- token 2
        )

    UNION ALL

    SELECT
        "block_timestamp",
        LOWER("token_address")         AS token_address,
        LOWER("to_address")            AS address,
        TRY_TO_NUMBER("value")         AS delta               -- tokens received
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
            '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
            '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
        )
),
balances AS (      /* running balances and rank to find current / previous per address-token pair */
    SELECT
        address,
        token_address,
        "block_timestamp",
        SUM(delta) OVER (PARTITION BY address, token_address
                         ORDER BY "block_timestamp"
                         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS balance,
        ROW_NUMBER()  OVER (PARTITION BY address, token_address
                         ORDER BY "block_timestamp" DESC)                AS rn
    FROM deltas
    WHERE address <> '0x0000000000000000000000000000000000000000'
),
latest_prev AS (   /* pick out current (rn=1) and previous (rn=2) balances */
    SELECT
        address,
        token_address,
        MAX(CASE WHEN rn = 1 THEN balance END) AS current_balance,
        MAX(CASE WHEN rn = 2 THEN balance END) AS previous_balance
    FROM balances
    WHERE rn <= 2
    GROUP BY address, token_address
),
aggregate_addr AS (   /* aggregate over both tokens per address */
    SELECT
        address,
        COALESCE(SUM(current_balance), 0)  AS current_total,
        COALESCE(SUM(previous_balance),0)  AS previous_total
    FROM latest_prev
    GROUP BY address
),
diffs AS (         /* absolute difference between current & previous totals */
    SELECT
        address,
        current_total,
        previous_total,
        ABS(current_total - previous_total) AS diff
    FROM aggregate_addr
)
SELECT
    address,
    current_total       AS current_balance,
    previous_total      AS previous_balance,
    diff                AS absolute_difference
FROM diffs
ORDER BY diff DESC
LIMIT 6;