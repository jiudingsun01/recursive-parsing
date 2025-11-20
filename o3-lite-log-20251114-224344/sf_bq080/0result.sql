WITH daily_counts AS (
    /* 1)  Keep only contract-creation traces inside the requested period
          and tag them by creator type                                   */
    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp"/1000000))       AS "event_date",
        CASE WHEN "trace_address" IS NULL THEN 1 ELSE 0 END    AS "user_created",
        CASE WHEN "trace_address" IS NULL THEN 0 ELSE 1 END    AS "contract_created"
    FROM
        CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE
        "trace_type" = 'create'
        AND TO_DATE(TO_TIMESTAMP("block_timestamp"/1000000))
              BETWEEN '2018-08-30' AND '2018-09-30'
), aggregated AS (
    /* 2)  Aggregate daily counts of each creator type                 */
    SELECT
        "event_date",
        SUM("user_created")        AS "user_created",
        SUM("contract_created")    AS "contract_created"
    FROM daily_counts
    GROUP BY "event_date"
), calendar AS (
    /* 3)  Build a calendar covering every day in the range            */
    SELECT
        DATEADD('day', seq4(), TO_DATE('2018-08-30')) AS "event_date"
    FROM TABLE(GENERATOR(ROWCOUNT => 32))      -- 32 days: 2018-08-30 … 2018-09-30
)
SELECT
    c."event_date",
    /* 4)  Cumulative totals (strictly increasing / non-decreasing)    */
    SUM(COALESCE(a."user_created",     0)) 
        OVER (ORDER BY c."event_date") AS "cumulative_user_contracts",
    SUM(COALESCE(a."contract_created", 0)) 
        OVER (ORDER BY c."event_date") AS "cumulative_contract_contracts"
FROM
    calendar  c
LEFT JOIN
    aggregated a
ON  c."event_date" = a."event_date"
ORDER BY
    c."event_date";