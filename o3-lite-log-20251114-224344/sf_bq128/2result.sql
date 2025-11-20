WITH target_patents AS (   -- U.S. patents filed 1-Jan-2014 through 1-Feb-2014 in required CPC areas
    SELECT
        p."id"                                       AS patent_id,
        p."title"                                    AS TITLE,
        p."abstract"                                 AS ABSTRACT,
        TRY_TO_DATE(p."date", 'YYYY-MM-DD')          AS publication_date,
        TRY_TO_DATE(a."date", 'YYYY-MM-DD')          AS filing_date
    FROM PATENTSVIEW.PATENTSVIEW."PATENT" p
    JOIN PATENTSVIEW.PATENTSVIEW."APPLICATION" a
          ON a."patent_id" = p."id"
    WHERE a."country" = 'US'
      AND TRY_TO_DATE(a."date", 'YYYY-MM-DD') BETWEEN DATE '2014-01-01' AND DATE '2014-02-01'
      AND EXISTS (
            SELECT 1
            FROM PATENTSVIEW.PATENTSVIEW."CPC_CURRENT" c
            WHERE c."patent_id" = p."id"
              AND (
                    (c."subsection_id" BETWEEN 'C05' AND 'C13')
                 OR c."group_id" IN ('A01G','A01H','A61K','A61P','A61Q',
                                     'B01F','B01J','B81B','B82B','B82Y',
                                     'G01N','G16H')
                  )
      )
),
backward AS (            -- count patents cited before filing date
    SELECT
        t.patent_id,
        COUNT(DISTINCT u."citation_id") AS backward_citations
    FROM target_patents t
    LEFT JOIN PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" u
           ON u."patent_id" = t.patent_id
          AND TRY_TO_DATE(u."date", 'YYYY-MM-DD') IS NOT NULL
          AND TRY_TO_DATE(u."date", 'YYYY-MM-DD') < t.filing_date
    GROUP BY t.patent_id
),
forward AS (             -- count citations received within 5 years after publication
    SELECT
        t.patent_id,
        COUNT(DISTINCT u."patent_id") AS forward_citations_first_5_years
    FROM target_patents t
    LEFT JOIN PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" u
           ON u."citation_id" = t.patent_id
          AND TRY_TO_DATE(u."date", 'YYYY-MM-DD') IS NOT NULL
          AND TRY_TO_DATE(u."date", 'YYYY-MM-DD') >= t.publication_date
          AND TRY_TO_DATE(u."date", 'YYYY-MM-DD') < DATEADD(year, 5, t.publication_date)
    GROUP BY t.patent_id
)
SELECT
    t.patent_id,
    t.TITLE,
    t.ABSTRACT,
    t.publication_date,
    COALESCE(b.backward_citations, 0)             AS backward_citations,
    COALESCE(f.forward_citations_first_5_years,0) AS forward_citations_first_5_years
FROM target_patents t
LEFT JOIN backward b ON b.patent_id = t.patent_id
LEFT JOIN forward  f ON f.patent_id = t.patent_id
ORDER BY t.patent_id;