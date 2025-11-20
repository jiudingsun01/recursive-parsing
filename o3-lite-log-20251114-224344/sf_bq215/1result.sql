WITH b2_us AS (
    /* 1.  All US patents with kind code B2 and grant date 2015-2018                              */
    SELECT 
        "publication_number",
        "citation"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "kind_code"   = 'B2'
      AND "grant_date" BETWEEN 20150101 AND 20181231
      AND "citation" IS NOT NULL
), -------------------------------------------------------------------
cited AS (
    /* 2.  Back-ward citations of the focal patents (keep only those with a publication number)  */
    SELECT
        b."publication_number"                        AS src_pub,
        c.value:"publication_number"::string          AS cited_pub
    FROM b2_us b,
         LATERAL FLATTEN(input => b."citation") c
    WHERE c.value:"publication_number" IS NOT NULL
), -------------------------------------------------------------------
cited_ipc4 AS (
    /* 3.  For each cited patent obtain its (distinct) 4-digit IPC codes                         */
    SELECT DISTINCT
        cited.src_pub                                  AS publication_number,
        SUBSTR(ipc_f.value:"code"::string, 1, 4)       AS ipc4
    FROM cited
    JOIN PATENTS.PATENTS.PUBLICATIONS cp
          ON cp."publication_number" = cited.cited_pub
    ,    LATERAL FLATTEN(input => cp."ipc") ipc_f
    WHERE ipc_f.value:"code" IS NOT NULL
), -------------------------------------------------------------------
ipc_counts AS (
    /* 4.  Count occurrences of each IPC4 in the cited set for every focal patent                */
    SELECT
        publication_number,
        ipc4,
        COUNT(*)                                        AS n_k
    FROM cited_ipc4
    GROUP BY publication_number, ipc4
), -------------------------------------------------------------------
orig_components AS (
    /* 5.  Sum of squares of counts and total counts per patent                                  */
    SELECT
        publication_number,
        SUM(n_k * n_k)                  AS sum_sq,
        SUM(n_k)                        AS total_n
    FROM ipc_counts
    GROUP BY publication_number
), -------------------------------------------------------------------
originality AS (
    /* 6.  Originality = 1 - Σ(n_k²) / (Σ n_k)²                                                  */
    SELECT
        publication_number,
        1 - (sum_sq::FLOAT / (total_n * total_n))       AS originality_score
    FROM orig_components
    WHERE total_n > 0
), -------------------------------------------------------------------
ranked AS (
    /* 7.  Rank patents by originality                                                           */
    SELECT
        publication_number,
        originality_score,
        ROW_NUMBER() OVER (ORDER BY originality_score DESC, publication_number) AS rn
    FROM originality
)
SELECT 
    publication_number,
    originality_score
FROM ranked
WHERE rn = 1;