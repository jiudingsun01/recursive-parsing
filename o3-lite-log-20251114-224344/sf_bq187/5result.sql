WITH "bnb_token" AS (
    /* identify the canonical ERC-20 contract for BNB */
    SELECT
        "address" AS "token_address"
    FROM
        ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKENS"
    WHERE
        UPPER("symbol") = 'BNB'
    QUALIFY                       -- keep the first (oldest) BNB contract should duplicates exist
        ROW_NUMBER() OVER (ORDER BY "block_number") = 1
),

/* create +/- balance deltas per address, ignoring the zero address itself */
"transfer_changes" AS (
    /* outgoing (negative) amounts */
    SELECT
        LOWER("from_address")       AS "address",
        -TRY_CAST("value" AS NUMBER(38,0))  AS "delta_wei"
    FROM
        ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS" t
        JOIN "bnb_token" b
          ON t."token_address" = b."token_address"
    WHERE
        LOWER("from_address") <> '0x0000000000000000000000000000000000000000'

    UNION ALL

    /* incoming (positive) amounts */
    SELECT
        LOWER("to_address")         AS "address",
        TRY_CAST("value" AS NUMBER(38,0))   AS "delta_wei"
    FROM
        ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS" t
        JOIN "bnb_token" b
          ON t."token_address" = b."token_address"
    WHERE
        LOWER("to_address") <> '0x0000000000000000000000000000000000000000'
),

/* aggregate deltas to get per-address balances, keeping only non-zero balances */
"balances" AS (
    SELECT
        "address",
        SUM("delta_wei") AS "balance_wei"
    FROM
        "transfer_changes"
    GROUP BY
        "address"
    HAVING
        SUM("delta_wei") <> 0
)

/* total circulating supply across all non-zero addresses, expressed in whole BNB (10^18 wei) */
SELECT
    SUM("balance_wei") / 1e18 AS "circulating_supply_bnb"
FROM
    "balances";