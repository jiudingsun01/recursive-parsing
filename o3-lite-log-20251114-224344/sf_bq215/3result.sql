WITH focal AS (
    /* 1.  US B2-granted patents between 2015-01-01 and 2018-12-31            */
    SELECT 
        p."publication_number",
        p."citation"
    FROM PATENTS.PATENTS.PUBLICATIONS AS p
    WHERE p."country_code" = 'US'
      AND p."kind_code"  = 'B2'
      AND p."grant_date" BETWEEN 20150101 AND 20181231
),

back_citations AS (
    /* 2.  Unnest backward patent citations of each focal patent              */
    SELECT
        f."publication_number"                                     AS focal_pub,
        COALESCE( ct.value:"publication_number"::string,           /* most common field */
                  ct.value:"patent_number"::string,                /* alternative field */
                  ct.value:"doc_number"::string,                   /* fallback          */
                  ct.value::string )                               AS cited_pub
    FROM focal AS f,
         LATERAL FLATTEN( input => f."citation" ) AS ct
    WHERE cited_pub IS NOT NULL
),

cited_ipc4 AS (
    /* 3.  Get 4-digit IPC codes of each cited patent                         */
    SELECT
        bc.focal_pub,
        SUBSTR( ipc_item.value:"code"::string, 1, 4 ) AS ipc4
    FROM back_citations AS bc
    JOIN PATENTS.PATENTS.PUBLICATIONS AS cp
          ON cp."publication_number" = bc.cited_pub
    ,    LATERAL FLATTEN( input => cp."ipc" ) AS ipc_item
    WHERE ipc_item.value:"code" IS NOT NULL
),

ipc_counts AS (
    /* 4.  Count occurrences of each 4-digit IPC code in the citations        */
    SELECT
        focal_pub,
        ipc4,
        COUNT(*) AS cnt
    FROM cited_ipc4
    GROUP BY focal_pub, ipc4
),

agg AS (
    /* 5.  Compute totals needed for originality                              */
    SELECT
        focal_pub,
        SUM(cnt)              AS total_cnt,
        SUM(cnt * cnt)        AS sum_sq_cnt
    FROM ipc_counts
    GROUP BY focal_pub
),

originality AS (
    /* 6.  Calculate Trajtenberg originality                                  */
    SELECT
        focal_pub                          AS "publication_number",
        1 - (sum_sq_cnt / (total_cnt * total_cnt)) 
                                           AS "originality_score"
    FROM agg
    WHERE total_cnt > 0
)

/* 7.  Return the US B2 patent with the highest originality (2015-2018)       */
SELECT *
FROM originality
ORDER BY "originality_score" DESC
LIMIT 1;