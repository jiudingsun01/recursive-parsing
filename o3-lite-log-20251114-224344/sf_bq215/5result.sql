/*------------------------------------------------------------
  Find the U.S. B2-kind patents granted between 2015-01-01 and 
  2018-12-31 that have the highest Trajtenberg-style ORIGINALITY
  index,   ORIGINALITY = 1 – Σ_k (c_k²) / (Σ_k c_k)² ,
  where  c_k  is the number of backward-cited patents that
  carry the same 4-digit IPC code k.
------------------------------------------------------------*/
WITH base_pubs AS (   -- candidate US-B2 grants in the period
    SELECT 
        "publication_number",
        "citation"
    FROM PATENTS.PATENTS."PUBLICATIONS"
    WHERE "country_code" = 'US'
      AND "kind_code"    = 'B2'
      AND "grant_date" BETWEEN 20150101 AND 20181231
),

backward_citations AS (      -- explode the backward-citation list
    SELECT 
        bp."publication_number"                    AS citing_pub,
        f.value:"publication_number"::string       AS cited_pub
    FROM  base_pubs bp,
          LATERAL FLATTEN(input => bp."citation") f
    WHERE f.value:"publication_number" IS NOT NULL
),

cited_ipc4 AS (              -- pull IPC codes of every cited patent
    SELECT
        bc.citing_pub,
        SUBSTR(ic.value:"code"::string,1,4)  AS ipc4
    FROM backward_citations  bc
    JOIN PATENTS.PATENTS."PUBLICATIONS" cp             -- cited patent
          ON cp."publication_number" = bc.cited_pub
    ,    LATERAL FLATTEN( input => cp."ipc") ic
    WHERE ic.value:"code" IS NOT NULL
),

ipc_counts AS (              -- count occurrences of each 4-digit IPC
    SELECT
        citing_pub,
        ipc4,
        COUNT(*) AS c_k
    FROM cited_ipc4
    GROUP BY citing_pub, ipc4
),

orig_calc AS (               -- compute Σ c_k²  and  Σ c_k
    SELECT
        citing_pub,
        SUM(c_k * c_k)              AS sum_ck_sq,
        SUM(c_k)                    AS sum_ck
    FROM ipc_counts
    GROUP BY citing_pub
    HAVING SUM(c_k) > 0
),

originality AS (             -- Trajtenberg originality index
    SELECT
        citing_pub  AS "publication_number",
        1 - (sum_ck_sq / (sum_ck * sum_ck)::FLOAT)  AS originality_score
    FROM orig_calc
)

SELECT 
    "publication_number",
    originality_score
FROM originality
ORDER BY originality_score DESC
LIMIT 1;