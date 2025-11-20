WITH
/*--------------------------------------------------------------------
  1.  Collect every confirmed “edge” (regular TX or accepted transition)
----------------------------------------------------------------------*/
edges AS (
        /* regular transactions */
        SELECT  "sender"                         AS sender,
                "to_addr"                        AS receiver,
                "id"                             AS tx_id,
                "block_timestamp"                AS block_ts
        FROM    CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
        WHERE   "success" = TRUE
        
        UNION ALL
        
        /* contract transitions */
        SELECT  "addr"                           AS sender,
                "recipient"                      AS receiver,
                "transaction_id"                 AS tx_id,
                "block_timestamp"                AS block_ts
        FROM    CRYPTO.CRYPTO_ZILLIQA.TRANSITIONS
        WHERE   "accepted" = TRUE
),
/*--------------------------------------------------------------------
  2.  How many outgoing txs does each address have?
----------------------------------------------------------------------*/
outgoing_cnt AS (
        SELECT  sender               AS addr,
                COUNT(*)             AS out_cnt
        FROM    edges
        GROUP BY sender
        HAVING  COUNT(*) <= 50                  -- filter-out very busy wallets
),
/*--------------------------------------------------------------------
  3.  First hop: from SOURCE -> some intermediate
----------------------------------------------------------------------*/
first_hop AS (
        SELECT  e.*
        FROM    edges e
        WHERE   e.sender = 'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
),
/*--------------------------------------------------------------------
  4.  Second hop: from the (same) intermediate -> DESTINATION
----------------------------------------------------------------------*/
second_hop AS (
        SELECT  e.*
        FROM    edges e
        WHERE   e.receiver = 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
)
/*--------------------------------------------------------------------
  5.  Stitch the two hops together, be sure:
        • same intermediate
        • chronological order
        • intermediate has ≤ 50 outgoing txs
----------------------------------------------------------------------*/
SELECT
    'zil1jrpjd8pjuv50cfkfr7eu6yrm3rn5u8rulqhqpz'
    || ' --(tx ' || LEFT(f.tx_id, 5) || '..)--> '
    || f.receiver
    || ' --(tx ' || LEFT(s.tx_id, 5) || '..)--> '
    || 'zil19nmxkh020jnequql9kvqkf3pkwm0j0spqtd26e'
        AS "2_HOP_PATH"
FROM       first_hop    f
JOIN       second_hop   s   ON  f.receiver = s.sender
                            AND f.block_ts < s.block_ts          -- chronological
JOIN       outgoing_cnt o   ON  o.addr    = f.receiver           -- ≤ 50 out-txs
ORDER BY   f.block_ts, s.block_ts;