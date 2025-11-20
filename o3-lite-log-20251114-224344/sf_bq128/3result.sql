WITH application_dates AS (
    SELECT
        "patent_id",
        MIN(TRY_TO_DATE("date")) AS filing_date
    FROM PATENTSVIEW.PATENTSVIEW.APPLICATION
    WHERE "country" = 'US'
    GROUP BY "patent_id"
),

candidate_patents AS (
    SELECT
        p."id"                                 AS patent_id,
        p."title"                              AS title,
        p."abstract"                           AS abstract,
        TRY_TO_DATE(p."date")                  AS pub_date,
        a.filing_date
    FROM PATENTSVIEW.PATENTSVIEW.PATENT p
    JOIN application_dates a
      ON p."id" = a."patent_id"
    WHERE a.filing_date BETWEEN '2014-01-01' AND '2014-02-01'
      AND p."country" = 'US'
      AND a.filing_date IS NOT NULL
      AND TRY_TO_DATE(p."date") IS NOT NULL
),

filtered_patents AS (
    SELECT DISTINCT
        c.patent_id,
        c.title,
        c.abstract,
        c.pub_date,
        c.filing_date
    FROM candidate_patents c
    JOIN PATENTSVIEW.PATENTSVIEW.CPC_CURRENT cc
      ON c.patent_id = cc."patent_id"
    WHERE cc."subsection_id" IN ('C05','C06','C07','C08','C09','C10','C11','C12','C13')
       OR cc."group_id" IN ('A01G','A01H','A61K','A61P','A61Q',
                            'B01F','B01J','B81B','B82B','B82Y',
                            'G01N','G16H')
),

backward_citations AS (
    SELECT
        fp.patent_id,
        COUNT(bc."citation_id") AS backward_count
    FROM filtered_patents fp
    LEFT JOIN PATENTSVIEW.PATENTSVIEW.USPATENTCITATION bc
      ON fp.patent_id = bc."patent_id"
     AND TRY_TO_DATE(bc."date") < fp.filing_date
    GROUP BY fp.patent_id
),

forward_citations AS (
    SELECT
        fp.patent_id,
        COUNT(fc."patent_id") AS forward_count
    FROM filtered_patents fp
    LEFT JOIN PATENTSVIEW.PATENTSVIEW.USPATENTCITATION fc
      ON fp.patent_id = fc."citation_id"
    JOIN PATENTSVIEW.PATENTSVIEW.PATENT cp
      ON fc."patent_id" = cp."id"
    WHERE TRY_TO_DATE(cp."date") BETWEEN fp.pub_date AND DATEADD(year, 5, fp.pub_date)
    GROUP BY fp.patent_id
)

SELECT
    fp.patent_id                          AS "patent_id",
    fp.title                              AS "title",
    fp.abstract                           AS "abstract",
    fp.pub_date                           AS "publication_date",
    COALESCE(b.backward_count, 0)         AS "backward_citations",
    COALESCE(f.forward_count, 0)          AS "forward_citations_5yr"
FROM filtered_patents fp
LEFT JOIN backward_citations b ON fp.patent_id = b.patent_id
LEFT JOIN forward_citations  f ON fp.patent_id = f.patent_id
ORDER BY fp.patent_id;