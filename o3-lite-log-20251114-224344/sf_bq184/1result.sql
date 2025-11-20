/* Daily cumulative counts of contracts created by
   – external EOAs (trace_address NULL or empty)
   – other contracts (trace_address not NULL / not empty)
   for every day from 2017-01-01 through 2021-12-31                  */

WITH date_series AS (          -- full calendar range
    SELECT
        DATEADD(day, n, '2017-01-01') AS "date"
    FROM (
        SELECT SEQ4() AS n
        FROM TABLE(GENERATOR(ROWCOUNT => 2000))   -- 2000 > needed ~1826 days
    )
    WHERE DATEADD(day, n, '2017-01-01') <= '2021-12-31'
),

created_traces AS (            -- “create” traces from both chains
    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000)) AS "event_date",
        CASE
            WHEN "trace_address" IS NULL OR TRIM("trace_address") = '' 
                 THEN 'external'
            ELSE 'contract'
        END AS "creator_type"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE LOWER("trace_type") = 'create'

    UNION ALL

    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000)) AS "event_date",
        CASE
            WHEN "trace_address" IS NULL OR TRIM("trace_address") = '' 
                 THEN 'external'
            ELSE 'contract'
        END AS "creator_type"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC.TRACES
    WHERE LOWER("trace_type") = 'create'
),

daily_new AS (                  -- new contracts per day
    SELECT
        "event_date",
        SUM(CASE WHEN "creator_type" = 'external'  THEN 1 ELSE 0 END) AS "external_new",
        SUM(CASE WHEN "creator_type" = 'contract' THEN 1 ELSE 0 END) AS "contract_new"
    FROM created_traces
    WHERE "event_date" BETWEEN '2017-01-01' AND '2021-12-31'
    GROUP BY "event_date"
),

calendar_with_counts AS (      -- ensure every date present
    SELECT
        ds."date",
        COALESCE(dn."external_new", 0)  AS "external_new",
        COALESCE(dn."contract_new", 0)  AS "contract_new"
    FROM date_series ds
    LEFT JOIN daily_new dn
           ON ds."date" = dn."event_date"
)

SELECT
    "date",
    SUM("external_new") OVER (ORDER BY "date"
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS "external_cumulative",
    SUM("contract_new") OVER (ORDER BY "date"
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS "contract_cumulative"
FROM calendar_with_counts
ORDER BY "date";