/* 1.  Pick all transfers that involve either of the two requested tokens
   2.  For every transfer create two “balance-change” records:
       – one for the sender  (balance decreases)
       – one for the receiver (balance increases)
       The magnitude of the change is the transferred “value”.
   3.  For every address take the greatest single-transfer absolute change
       (this equals the transfer amount because we only need the size
        of the jump between the previous and current balance).
   4.  Return the six addresses with the largest such jumps, 
       skipping the all-zero address.                                            */
WITH token_moves AS (
    SELECT
        LOWER("token_address")      AS token_addr ,
        LOWER("from_address")       AS from_addr  ,
        LOWER("to_address")         AS to_addr    ,
        TRY_TO_NUMBER("value")      AS amt
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
          '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
          '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
    )
      AND "value" IS NOT NULL
), balance_changes AS (
    /* sender side  */
    SELECT from_addr AS address , amt AS abs_change
    FROM token_moves
    WHERE from_addr IS NOT NULL
    UNION ALL
    /* receiver side */
    SELECT to_addr   AS address , amt AS abs_change
    FROM token_moves
    WHERE to_addr IS NOT NULL
), max_change_per_address AS (
    SELECT
        address ,
        MAX(abs_change) AS biggest_jump
    FROM balance_changes
    WHERE address <> '0x0000000000000000000000000000000000000000'
    GROUP BY address
)
SELECT
    address
FROM max_change_per_address
ORDER BY biggest_jump DESC
LIMIT 6;