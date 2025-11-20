/* --------------------------------------------------------------------
   U.S. patents published 2014-01-01 – 2014-02-01 in chemistry/
   biology/medical CPC domains, with:
     • title & abstract
     • publication date
     • # backward citations (cited patents published before the
       focal patent’s earliest U.S. filing date)
     • # forward citations received within 5 years of publication
   -------------------------------------------------------------------- */
WITH
/* 1.  Earliest U.S. filing date for each patent */
"filing_dates" AS (
    SELECT
        "patent_id",
        MIN("date") AS "filing_date"
    FROM PATENTSVIEW.PATENTSVIEW.APPLICATION
    WHERE "country" = 'US'
    GROUP BY "patent_id"
),

/* 2.  Patents in the required time window and technology scope */
"relevant_patents" AS (
    SELECT DISTINCT
        p."id"        AS "patent_id",
        p."title"     AS "patent_title",
        p."abstract"  AS "patent_abstract",
        p."date"      AS "publication_date"
    FROM PATENTSVIEW.PATENTSVIEW.PATENT      p
    JOIN PATENTSVIEW.PATENTSVIEW.CPC_CURRENT c
          ON c."patent_id" = p."id"
    WHERE p."country" = 'US'
      AND p."date" BETWEEN '2014-01-01' AND '2014-02-01'
      AND (
            c."subsection_id" IN ('C05','C06','C07','C08','C09',
                                  'C10','C11','C12','C13')
         OR c."group_id"      IN ('A01G','A01H','A61K','A61P','A61Q',
                                  'B01F','B01J','B81B','B82B','B82Y',
                                  'G01N','G16H')
          )
),

/* 3.  Backward citation counts */
"backward_citations" AS (
    SELECT
        uc."patent_id",
        COUNT(DISTINCT uc."citation_id") AS "backward_cnt"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN "filing_dates" fd
          ON fd."patent_id" = uc."patent_id"
    JOIN PATENTSVIEW.PATENTSVIEW.PATENT cited
          ON cited."id" = uc."citation_id"
    WHERE cited."date" < fd."filing_date"
    GROUP BY uc."patent_id"
),

/* 4.  Forward citation counts within 5 years of publication */
"forward_citations" AS (
    SELECT
        uc."citation_id"                     AS "patent_id",
        COUNT(DISTINCT uc."patent_id")       AS "forward_5yr_cnt"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN PATENTSVIEW.PATENTSVIEW.PATENT citing
          ON citing."id" = uc."patent_id"      /* later patent */
    JOIN PATENTSVIEW.PATENTSVIEW.PATENT cited
          ON cited."id" = uc."citation_id"     /* current patent */
    WHERE cited."country" = 'US'
      AND cited."date" BETWEEN '2014-01-01' AND '2014-02-01'
      AND citing."date"  >  cited."date"
      AND citing."date" <= DATEADD(year, 5, cited."date")
    GROUP BY uc."citation_id"
)

/* 5.  Final combined result */
SELECT
    rp."patent_id",
    rp."patent_title"     AS "title",
    rp."patent_abstract"  AS "abstract",
    rp."publication_date",
    COALESCE(bc."backward_cnt"   , 0) AS "backward_citations",
    COALESCE(fc."forward_5yr_cnt", 0) AS "forward_citations_5yr"
FROM "relevant_patents"      rp
LEFT JOIN "backward_citations" bc ON bc."patent_id" = rp."patent_id"
LEFT JOIN "forward_citations"  fc ON fc."patent_id" = rp."patent_id"
ORDER BY rp."patent_id";