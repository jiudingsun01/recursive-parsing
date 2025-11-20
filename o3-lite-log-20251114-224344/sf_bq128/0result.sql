WITH relevant_patents AS (
    /* 1.  Patents filed between 2014-01-01 and 2014-02-01 (application date),
           U.S. only, and in the required CPC scopes                                            */
    SELECT DISTINCT
           p."id"                                   AS patent_id,
           p."title",
           p."abstract",
           TRY_TO_DATE(p."date")                    AS publication_date,
           TRY_TO_DATE(a."date")                    AS filing_date
    FROM   PATENTSVIEW.PATENTSVIEW.PATENT        p
    JOIN   PATENTSVIEW.PATENTSVIEW.APPLICATION   a   ON p."id" = a."patent_id"
    JOIN   PATENTSVIEW.PATENTSVIEW.CPC_CURRENT   c   ON p."id" = c."patent_id"
    WHERE  p."country" = 'US'
      AND  TRY_TO_DATE(a."date") BETWEEN '2014-01-01' AND '2014-02-01'
      AND  TRY_TO_DATE(p."date") IS NOT NULL
      AND  TRY_TO_DATE(a."date") IS NOT NULL
      AND ( (c."subsection_id" BETWEEN 'C05' AND 'C13')
             OR c."group_id" IN ('A01G','A01H','A61K','A61P','A61Q',
                                 'B01F','B01J',
                                 'B81B','B82B','B82Y',
                                 'G01N','G16H') )
),
/* 2. Backward citations: patents cited by the focal patent
      with citation publication date earlier than filing date                        */
backward AS (
    SELECT  rp.patent_id,
            COUNT(DISTINCT bc."citation_id") AS backward_cnt
    FROM    relevant_patents                       rp
    LEFT JOIN PATENTSVIEW.PATENTSVIEW.USPATENTCITATION bc
           ON bc."patent_id" = rp.patent_id
    WHERE   bc."citation_id" IS NOT NULL
      AND   TRY_TO_DATE(bc."date") IS NOT NULL
      AND   TRY_TO_DATE(bc."date") < rp.filing_date
    GROUP BY rp.patent_id
),
/* 3. Forward citations within five years after publication                          */
forward AS (
    SELECT  rp.patent_id,
            COUNT(DISTINCT fc."patent_id") AS forward_cnt
    FROM    relevant_patents                       rp
    LEFT JOIN PATENTSVIEW.PATENTSVIEW.USPATENTCITATION fc
           ON fc."citation_id" = rp.patent_id
    LEFT JOIN PATENTSVIEW.PATENTSVIEW.PATENT citing
           ON citing."id" = fc."patent_id"
    WHERE   fc."patent_id" IS NOT NULL
      AND   TRY_TO_DATE(citing."date") IS NOT NULL
      AND   TRY_TO_DATE(citing."date") >= rp.publication_date
      AND   TRY_TO_DATE(citing."date") <= DATEADD(year, 5, rp.publication_date)
    GROUP BY rp.patent_id
)
/* 4. Final result                                                                  */
SELECT  rp.patent_id,
        rp."title"                               AS title,
        rp."abstract"                            AS abstract,
        rp.publication_date,
        COALESCE(b.backward_cnt, 0)              AS backward_citations,
        COALESCE(f.forward_cnt, 0)               AS forward_citations_5yr
FROM    relevant_patents   rp
LEFT JOIN backward         b  ON b.patent_id = rp.patent_id
LEFT JOIN forward          f  ON f.patent_id = rp.patent_id
ORDER BY rp.publication_date, rp.patent_id;