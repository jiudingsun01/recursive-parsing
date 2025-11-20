WITH base AS (
    /* 1.  Patents filed (application date) between 2014-01-01 and 2014-02-01, U.S. only                  */
    SELECT
        p."id"                         AS patent_id,
        p."title",
        p."abstract",
        p."date"                       AS publication_date,
        MIN(a."date")                  AS application_date
    FROM PATENTSVIEW.PATENTSVIEW.PATENT         p
    JOIN PATENTSVIEW.PATENTSVIEW.APPLICATION    a
          ON p."id" = a."patent_id"
    WHERE p."country" = 'US'
      AND a."date" BETWEEN '2014-01-01' AND '2014-02-01'
    GROUP BY p."id", p."title", p."abstract", p."date"
),
/* 2.  Keep only chemistry / biology / medical patents (see task definition)                              */
field_filter AS (
    SELECT DISTINCT "patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT
    WHERE
          /* subsection C05 … C13 */
          "subsection_id" IN ('C05','C06','C07','C08','C09','C10','C11','C12','C13')
       OR /* or specific group id list                                */
          "group_id" IN ('A01G','A01H','A61K','A61P','A61Q',
                         'B01F','B01J',
                         'B81B','B82B','B82Y',
                         'G01N','G16H')
),
base_filtered AS (
    SELECT b.*
    FROM base b
    JOIN field_filter f
          ON f."patent_id" = b.patent_id
),
/* 3.  Backward citations – cited patents whose publication date is earlier than the filing date          */
backward AS (
    SELECT
        bf.patent_id,
        COUNT(DISTINCT u."citation_id") AS backward_citations
    FROM base_filtered                       bf
    LEFT JOIN PATENTSVIEW.PATENTSVIEW.USPATENTCITATION  u
           ON u."patent_id" = bf.patent_id
    LEFT JOIN PATENTSVIEW.PATENTSVIEW.PATENT            pc
           ON pc."id" = u."citation_id"
    WHERE pc."date" IS NOT NULL
      AND pc."date" < bf.application_date
    GROUP BY bf.patent_id
),
/* 4.  Forward citations – citing patents published within 5 years after the current patent’s publication */
forward AS (
    SELECT
        bf.patent_id,
        COUNT(DISTINCT u."patent_id") AS forward_citations_5y
    FROM base_filtered                       bf
    LEFT JOIN PATENTSVIEW.PATENTSVIEW.USPATENTCITATION  u
           ON u."citation_id" = bf.patent_id           -- current patent is being cited
    LEFT JOIN PATENTSVIEW.PATENTSVIEW.PATENT            pciting
           ON pciting."id" = u."patent_id"             -- the citing patent
    WHERE pciting."date" IS NOT NULL
      AND pciting."date" >= bf.publication_date
      AND pciting."date" <= DATEADD(year, 5, bf.publication_date)
    GROUP BY bf.patent_id
)
/* 5.  Final result                                                                                        */
SELECT
    bf.patent_id                                              AS "patent_id",
    bf."title"                                                AS "title",
    bf."abstract"                                             AS "abstract",
    bf.publication_date                                       AS "publication_date",
    COALESCE(b.backward_citations, 0)                         AS "backward_citations",
    COALESCE(f.forward_citations_5y, 0)                       AS "forward_citations_5y"
FROM base_filtered bf
LEFT JOIN backward b  ON b.patent_id = bf.patent_id
LEFT JOIN forward  f  ON f.patent_id = bf.patent_id
ORDER BY bf.publication_date, bf.patent_id;