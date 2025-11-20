WITH date_range AS (                         -- every day in the requested interval
    SELECT DATEADD(day, seq4(), '2018-08-30') AS event_date
    FROM TABLE(GENERATOR(ROWCOUNT => 32))     -- 32 rows give 2018-08-30 … 2018-09-30 (inclusive)
),

creations AS (                               -- daily new contract-creation traces
    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))             AS event_date,
        CASE
            WHEN "trace_address" IS NULL THEN 'external_user'
            ELSE 'contract'
        END                                                           AS creator_type,
        COUNT(*)                                                      AS daily_new
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'
      AND TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))
            BETWEEN '2018-08-30' AND '2018-09-30'
    GROUP BY event_date, creator_type
),

daily AS (                                   -- ensure each date appears
    SELECT
        d.event_date,
        COALESCE(e.daily_new, 0) AS external_new,
        COALESCE(c.daily_new, 0) AS contract_new
    FROM date_range d
    LEFT JOIN creations e
           ON d.event_date = e.event_date
          AND e.creator_type = 'external_user'
    LEFT JOIN creations c
           ON d.event_date = c.event_date
          AND c.creator_type = 'contract'
),

cumulative AS (                              -- running cumulative sums
    SELECT
        event_date,
        SUM(external_new) OVER (ORDER BY event_date
                                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
            AS external_user_cumulative,
        SUM(contract_new)  OVER (ORDER BY event_date
                                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
            AS contract_created_by_contracts_cumulative
    FROM daily
)

SELECT *
FROM cumulative
ORDER BY event_date;