WITH target_patents AS (
    /* 1.  US-granted patents (kind code B2) with grant dates between 2015-01-01 and 2018-12-31 */
    SELECT 
        "publication_number"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "kind_code"   = 'B2'
      AND "grant_date" BETWEEN 20150101 AND 20181231
),

backward_citations AS (
    /* 2.  All backward (cited) patents for the target patents                     */
    SELECT  
        tp."publication_number"                                 AS pub,
        cit.value:"publication_number"::STRING                  AS cited_pub
    FROM target_patents  tp
    JOIN PATENTS.PATENTS.PUBLICATIONS p
          ON p."publication_number" = tp."publication_number"
    ,   LATERAL FLATTEN(input => p."citation") cit
    WHERE cit.value:"publication_number" IS NOT NULL
),

cited_ipc4 AS (
    /* 3.  Extract 4-digit IPC codes of every cited patent                         */
    SELECT
        bc.pub                                                 AS publication_number,
        SUBSTR(ipc_f.value:"code"::STRING,1,4)                 AS ipc4
    FROM backward_citations bc
    JOIN PATENTS.PATENTS.PUBLICATIONS cp
          ON cp."publication_number" = bc.cited_pub
    ,   LATERAL FLATTEN(input => cp."ipc") ipc_f
    WHERE ipc_f.value:"code" IS NOT NULL
),

ipc_counts AS (
    /* 4.  Count occurrences of each 4-digit IPC in the cited set                 */
    SELECT
        publication_number,
        ipc4,
        COUNT(*)                                              AS occ
    FROM cited_ipc4
    GROUP BY publication_number, ipc4
),

totals AS (
    /* 5.  Total number of IPC occurrences per patent                             */
    SELECT
        publication_number,
        SUM(occ)                                              AS total_occ
    FROM ipc_counts
    GROUP BY publication_number
),

originality_scores AS (
    /* 6.  Compute Trajtenberg-style ORIGINALITY                                  */
    SELECT
        ic.publication_number,
        1 - SUM( POWER(ic.occ::FLOAT / t.total_occ, 2) )      AS originality
    FROM ipc_counts ic
    JOIN totals t
      ON ic.publication_number = t.publication_number
    GROUP BY ic.publication_number, t.total_occ
)

SELECT 
    publication_number,
    originality
FROM originality_scores
ORDER BY originality DESC
LIMIT 1;