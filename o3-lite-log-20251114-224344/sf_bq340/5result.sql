/* ------------------------------------------------------------------
   Find the 6 Ethereum addresses (except the all-zero address) that
   show the largest absolute difference between their net balances of

     • 0x0d8775f648430679a709e98d2b0cb6250d2887ef0   (token “previous”)
     • 0x1e15c05cbad367f044cbfbafda3d9a1510db5513   (token “current”)

   Net balance = Σ(inflows) − Σ(outflows) computed from the complete
   history of ERC-20 transfers in CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
-------------------------------------------------------------------*/

WITH transfers AS (          -- only the two tokens we care about
    SELECT
        LOWER("token_address")  AS token_addr,
        LOWER("from_address")   AS from_addr,
        LOWER("to_address")     AS to_addr,
        TRY_CAST("value" AS NUMBER) AS val
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
          '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',   -- previous
          '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'    -- current
    )
),

-- aggregate inflows & outflows per address per token
balances AS (
    SELECT
        addr,
        token_addr,
        SUM(inflow) - SUM(outflow) AS balance
    FROM (
        -- inflows --------------------------------------------------
        SELECT
            to_addr  AS addr,
            token_addr,
            val      AS inflow,
            0        AS outflow
        FROM transfers
        UNION ALL
        -- outflows -------------------------------------------------
        SELECT
            from_addr AS addr,
            token_addr,
            0         AS inflow,
            val       AS outflow
        FROM transfers
    )
    GROUP BY addr, token_addr
),

-- pivot the two token balances to columns
pivoted AS (
    SELECT
        addr,
        COALESCE(MAX(CASE WHEN token_addr = '0x0d8775f648430679a709e98d2b0cb6250d2887ef0' THEN balance END), 0) AS prev_balance,
        COALESCE(MAX(CASE WHEN token_addr = '0x1e15c05cbad367f044cbfbafda3d9a1510db5513' THEN balance END), 0) AS curr_balance
    FROM balances
    GROUP BY addr
)

SELECT
    addr                         AS "ADDRESS",
    prev_balance                 AS "PREVIOUS_BALANCE",
    curr_balance                 AS "CURRENT_BALANCE",
    ABS(prev_balance - curr_balance) AS "ABS_DIFF"
FROM pivoted
WHERE addr <> '0x0000000000000000000000000000000000000000'   -- exclude burn / zero address
ORDER BY ABS(prev_balance - curr_balance) DESC
LIMIT 6;