WITH target_patents AS (
    /* 1.  Patents filed (application filed in US) between 2014-01-01 and 2014-02-01
            and belonging to the required CPC chemistry / biology / medical scope          */
    SELECT DISTINCT
           p."id"                                AS patent_id,
           p."title"                             AS "title",
           p."abstract"                          AS "abstract",
           TRY_TO_DATE(p."date")                 AS pub_date,          -- publication / grant
           TRY_TO_DATE(a."date")                 AS filing_date
    FROM  PATENTSVIEW.PATENTSVIEW.PATENT       p
    JOIN  PATENTSVIEW.PATENTSVIEW.APPLICATION  a
          ON p."id" = a."patent_id"
    WHERE a."country" = 'US'
      AND TRY_TO_DATE(a."date") BETWEEN '2014-01-01' AND '2014-02-01'
      AND EXISTS (
            SELECT 1
            FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT cc
            WHERE cc."patent_id" = p."id"
              AND (
                    cc."subsection_id" IN ('C05','C06','C07','C08','C09',
                                           'C10','C11','C12','C13')
                 OR cc."group_id"      IN ('A01G','A01H','A61K','A61P','A61Q',
                                           'B01F','B01J','B81B','B82B','B82Y',
                                           'G01N','G16H')
                  )
      )
),
/* 2.  Backward citations (cited patents before filing date) */
backward_cte AS (
    SELECT  t.patent_id,
            COUNT(*) AS backward_ct
    FROM    target_patents t
    JOIN    PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
            ON uc."patent_id" = t.patent_id
    WHERE   TRY_TO_DATE(uc."date") IS NOT NULL
      AND   TRY_TO_DATE(uc."date") <= t.filing_date
    GROUP BY t.patent_id
),
/* 3.  Forward citations within 5 years after publication */
forward_cte AS (
    SELECT  t.patent_id,
            COUNT(*) AS forward_ct
    FROM    target_patents t
    JOIN    PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
            ON uc."citation_id" = t.patent_id           -- patents that cite the target patent
    JOIN    PATENTSVIEW.PATENTSVIEW.PATENT cp            -- citing patents
            ON cp."id" = uc."patent_id"
    WHERE   TRY_TO_DATE(cp."date") IS NOT NULL
      AND   TRY_TO_DATE(cp."date") <= DATEADD(year, 5, t.pub_date)
    GROUP BY t.patent_id
)
/* 4.  Final output */
SELECT
       t.patent_id,
       t."title",
       t."abstract",
       t.pub_date                     AS publication_date,
       COALESCE(b.backward_ct, 0)     AS backward_citation_cnt,
       COALESCE(f.forward_ct, 0)      AS forward_citation_cnt_5yr
FROM   target_patents t
LEFT JOIN backward_cte b ON b.patent_id = t.patent_id
LEFT JOIN forward_cte  f ON f.patent_id = t.patent_id
ORDER BY t.pub_date, t.patent_id;