WITH candidate_patents AS (
    /* 1.  Patents filed between 2014-01-01 and 2014-02-01,
           having CPC in the required bio/chem/med sets          */
    SELECT DISTINCT
           p."id"                                       AS patent_id,
           p."title",
           p."abstract",
           p."date"                                     AS publication_date_raw,
           a."date"                                     AS filing_date_raw
    FROM   PATENTSVIEW.PATENTSVIEW.PATENT      p
    JOIN   PATENTSVIEW.PATENTSVIEW.APPLICATION a
           ON p."id" = a."patent_id"
    JOIN   PATENTSVIEW.PATENTSVIEW.CPC_CURRENT cc
           ON cc."patent_id" = p."id"
    WHERE  p."country" = 'US'
      AND  TRY_TO_DATE(a."date") BETWEEN '2014-01-01' AND '2014-02-01'
      AND (
              cc."subsection_id" IN ('C05','C06','C07','C08','C09','C10','C11','C12','C13')
           OR cc."group_id"      IN ('A01G','A01H','A61K','A61P','A61Q',
                                      'B01F','B01J','B81B','B82B','B82Y',
                                      'G01N','G16H')
          )
),

/* 2.  Backward citations (cited patents with citation date earlier than filing date) */
backward_counts AS (
    SELECT
        cp.patent_id,
        COUNT(DISTINCT bc."citation_id") AS backward_citations
    FROM   candidate_patents cp
    LEFT  JOIN PATENTSVIEW.PATENTSVIEW.USPATENTCITATION bc
           ON bc."patent_id" = cp.patent_id
          AND TRY_TO_DATE(bc."date") IS NOT NULL
          AND TRY_TO_DATE(cp.filing_date_raw) IS NOT NULL
          AND TRY_TO_DATE(bc."date") <  TRY_TO_DATE(cp.filing_date_raw)
    GROUP BY cp.patent_id
),

/* 3.  Forward citations within 5 years from publication */
forward_counts AS (
    SELECT
        cp.patent_id,
        COUNT(DISTINCT fc."patent_id") AS forward_citations_5yr
    FROM   candidate_patents cp
    LEFT  JOIN PATENTSVIEW.PATENTSVIEW.USPATENTCITATION fc
           ON fc."citation_id" = cp.patent_id
    LEFT  JOIN PATENTSVIEW.PATENTSVIEW.PATENT p_citing
           ON p_citing."id" = fc."patent_id"
          AND TRY_TO_DATE(p_citing."date") IS NOT NULL
          AND TRY_TO_DATE(cp.publication_date_raw) IS NOT NULL
          AND TRY_TO_DATE(p_citing."date")
              <= DATEADD(year, 5, TRY_TO_DATE(cp.publication_date_raw))
    GROUP BY cp.patent_id
)

/* 4.  Final output */
SELECT
       cp.patent_id                         AS "patent_id",
       cp."title"                           AS "title",
       cp."abstract"                        AS "abstract",
       TRY_TO_DATE(cp.publication_date_raw) AS "publication_date",
       COALESCE(b.backward_citations, 0)    AS "backward_citations",
       COALESCE(f.forward_citations_5yr, 0) AS "forward_citations_5yr"
FROM   candidate_patents cp
LEFT  JOIN backward_counts b ON b.patent_id = cp.patent_id
LEFT  JOIN forward_counts  f ON f.patent_id = cp.patent_id
ORDER BY cp.patent_id;