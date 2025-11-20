WITH focal AS (   -- 1.  US-granted (B2) patents, 2015-2018
    SELECT 
        "publication_number"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "kind_code"      = 'B2'
      AND "grant_date" BETWEEN 20150101 AND 20181231
),

cited_ipc4 AS (   -- 2. IPC 4-digit codes of all backward-cited patents
    SELECT
        pm."publication_number"                     AS focal_pub,
        SUBSTR(ipc_flat.value:"code"::STRING,1,4)   AS ipc4
    FROM PATENTS.PATENTS.PUBLICATIONS pm
         , LATERAL FLATTEN(input => pm."citation")         cit        -- backward citations
         JOIN PATENTS.PATENTS.PUBLICATIONS pc
              ON pc."publication_number" = cit.value:"publication_number"::STRING
         , LATERAL FLATTEN(input => pc."ipc")                ipc_flat  -- IPC of cited patents
    WHERE pm."country_code" = 'US'
      AND pm."kind_code"    = 'B2'
      AND pm."grant_date" BETWEEN 20150101 AND 20181231
      AND ipc_flat.value:"code" IS NOT NULL
),

code_counts AS (   -- 3. occurrences of each IPC4 in cited set of every focal patent
    SELECT
        focal_pub,
        ipc4,
        COUNT(*) AS cnt
    FROM cited_ipc4
    GROUP BY focal_pub, ipc4
),

agg AS (   -- 4. sum of squares and totals per focal patent
    SELECT
        focal_pub,
        SUM(cnt * cnt)                 AS sum_sq,
        SUM(cnt)                       AS total_cnt
    FROM code_counts
    GROUP BY focal_pub
),

originality AS (   -- 5. compute originality score
    SELECT
        focal_pub                                                AS publication_number,
        1 - (sum_sq::FLOAT) / (POWER(total_cnt,2))               AS originality_score
    FROM agg
    WHERE total_cnt > 0
)

-- 6. pick the patent with the highest originality
SELECT 
    publication_number,
    ROUND(originality_score, 4) AS originality_score
FROM originality
ORDER BY originality_score DESC
LIMIT 1;