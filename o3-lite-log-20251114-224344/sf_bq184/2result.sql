/* -------------------------------------------------------------
   Daily cumulative counts of smart-contract creations (2017-2021)
   ------------------------------------------------------------- */
WITH calendar AS (            /* Every day from 2017-01-01 to 2021-12-31 */
    SELECT 
        DATEADD(day, SEQ4(), '2017-01-01'::date) AS "EVENT_DATE"
    FROM TABLE(GENERATOR(ROWCOUNT => 2000))      /* 2000 > 5-year span */
    WHERE DATEADD(day, SEQ4(), '2017-01-01'::date) <= '2021-12-31'::date
), traces_union AS (          /* Contract-creation traces from both chains */
    SELECT 
        "block_timestamp",
        "trace_address"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'

    UNION ALL

    SELECT 
        "block_timestamp",
        "trace_address"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC.TRACES
    WHERE "trace_type" = 'create'
), daily_creations AS (       /* Per-day counts split by creator type */
    SELECT
        DATE_TRUNC('day',
                   TO_TIMESTAMP_NTZ("block_timestamp" / 1000000))::date
                   AS "EVENT_DATE",
        COUNT_IF("trace_address" IS NULL)     AS "EXT_CREATED",
        COUNT_IF("trace_address" IS NOT NULL) AS "CONTRACT_CREATED"
    FROM traces_union
    GROUP BY 1
), joined AS (                /* Ensure every calendar day is present */
    SELECT 
        cal."EVENT_DATE",
        COALESCE(dc."EXT_CREATED",      0) AS "EXT_CREATED",
        COALESCE(dc."CONTRACT_CREATED", 0) AS "CONTRACT_CREATED"
    FROM calendar cal
    LEFT JOIN daily_creations dc
           ON cal."EVENT_DATE" = dc."EVENT_DATE"
), cumulative AS (            /* Build monotonically increasing totals */
    SELECT
        "EVENT_DATE",
        SUM("EXT_CREATED")      OVER (ORDER BY "EVENT_DATE"
                                      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                                  AS "CUM_EXT_CREATED",
        SUM("CONTRACT_CREATED") OVER (ORDER BY "EVENT_DATE"
                                      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                                  AS "CUM_CONTRACT_CREATED"
    FROM joined
)
SELECT *
FROM cumulative
ORDER BY "EVENT_DATE";