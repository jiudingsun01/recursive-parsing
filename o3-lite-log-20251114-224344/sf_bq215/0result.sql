WITH base AS (
    /* 1.  US B2-kind patents granted 2015-2018 and their backward citations */
    SELECT 
        p."publication_number"                           AS patent_pub,
        f.value:"publication_number"::string             AS cited_pub
    FROM PATENTS.PATENTS.PUBLICATIONS AS p,
         LATERAL FLATTEN(input => p."citation") AS f
    WHERE p."country_code" = 'US'
      AND p."kind_code"    = 'B2'
      AND p."grant_date"  BETWEEN 20150101 AND 20181231
      AND f.value:"publication_number" IS NOT NULL
), cited_ipcs AS (
    /* 2. 4-digit IPC codes of cited publications */
    SELECT 
        b.patent_pub,
        SUBSTR(fi.value:"code"::string, 1, 4)            AS ipc4
    FROM base AS b
    JOIN PATENTS.PATENTS.PUBLICATIONS AS c
          ON c."publication_number" = b.cited_pub
    ,    LATERAL FLATTEN(input => c."ipc") AS fi
    WHERE fi.value:"code" IS NOT NULL
), ipc_counts AS (
    /* 3. Count occurrences of each IPC4 per focal patent */
    SELECT 
        patent_pub,
        ipc4,
        COUNT(*)                                         AS n_k
    FROM cited_ipcs
    GROUP BY patent_pub, ipc4
), agg AS (
    /* 4. Aggregate counts for originality calculation */
    SELECT
        patent_pub                                       AS publication_number,
        SUM(n_k)                                         AS total_n,
        SUM(POWER(n_k, 2))                               AS sum_sq
    FROM ipc_counts
    GROUP BY patent_pub
), originality_calc AS (
    /* 5. Calculate originality: 1 − Σ(n_k²) / (Σ n_k)² */
    SELECT
        publication_number,
        1 - (sum_sq::FLOAT) / POWER(total_n, 2)          AS originality
    FROM agg
    WHERE total_n > 0
), max_orig AS (
    /* 6. Identify highest originality */
    SELECT MAX(originality) AS max_originality
    FROM originality_calc
)
SELECT 
    o.publication_number,
    o.originality
FROM originality_calc AS o
JOIN max_orig AS m
      ON o.originality = m.max_originality
ORDER BY o.publication_number
LIMIT 1;