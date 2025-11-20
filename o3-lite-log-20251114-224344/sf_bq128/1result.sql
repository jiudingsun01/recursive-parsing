WITH cpc_filter AS (   -- patents in the required CPC scopes
    SELECT DISTINCT "patent_id"
    FROM PATENTSVIEW.PATENTSVIEW."CPC_CURRENT"
    WHERE  "subsection_id" IN ('C05','C06','C07','C08','C09','C10','C11','C12','C13')
        OR "group_id" IN ('A01G','A01H','A61K','A61P','A61Q',
                          'B01F','B01J','B81B','B82B','B82Y',
                          'G01N','G16H')
),

patent_core AS (   -- basic patent information (US only) with valid publication dates
    SELECT
        p."id"                           AS "PATENT_ID",
        p."title"                        AS "TITLE",
        p."abstract"                     AS "ABSTRACT",
        TRY_TO_DATE(p."date")            AS "PUBLICATION_DATE"
    FROM PATENTSVIEW.PATENTSVIEW."PATENT" p
    WHERE p."country" = 'US'
      AND TRY_TO_DATE(p."date") IS NOT NULL
),

app_dates AS (      -- earliest valid filing date for each patent
    SELECT
        a."patent_id"                    AS "PATENT_ID",
        MIN(TRY_TO_DATE(a."date"))       AS "FILING_DATE"
    FROM PATENTSVIEW.PATENTSVIEW."APPLICATION" a
    WHERE TRY_TO_DATE(a."date") IS NOT NULL
    GROUP BY a."patent_id"
),

base_patents AS (    -- patents of interest: in window & CPC scope
    SELECT
        pc."PATENT_ID",
        pc."TITLE",
        pc."ABSTRACT",
        pc."PUBLICATION_DATE",
        ad."FILING_DATE"
    FROM patent_core  pc
    JOIN app_dates    ad  ON pc."PATENT_ID" = ad."PATENT_ID"
    JOIN cpc_filter   cf  ON cf."patent_id" = pc."PATENT_ID"
    WHERE ad."FILING_DATE" BETWEEN '2014-01-01' AND '2014-02-01'
),

backward_ct AS (     -- count backward citations made before filing date
    SELECT
        bp."PATENT_ID",
        COUNT(DISTINCT uc."citation_id") AS "BACKWARD_CITATIONS"
    FROM base_patents bp
    LEFT JOIN PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" uc
           ON uc."patent_id" = bp."PATENT_ID"
          AND TRY_TO_DATE(uc."date") IS NOT NULL
          AND TRY_TO_DATE(uc."date") < bp."FILING_DATE"
    GROUP BY bp."PATENT_ID"
),

forward_ct AS (      -- count forward citations within 5 years after publication
    SELECT
        bp."PATENT_ID",
        COUNT(DISTINCT uc."patent_id")  AS "FORWARD_CITATIONS_5YR"
    FROM base_patents bp
    LEFT JOIN PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" uc
           ON uc."citation_id" = bp."PATENT_ID"
    LEFT JOIN PATENTSVIEW.PATENTSVIEW."PATENT" pc
           ON pc."id" = uc."patent_id"
    WHERE TRY_TO_DATE(pc."date") IS NOT NULL
      AND TRY_TO_DATE(pc."date") BETWEEN bp."PUBLICATION_DATE"
                                     AND DATEADD(year, 5, bp."PUBLICATION_DATE")
    GROUP BY bp."PATENT_ID"
)

SELECT
    bp."PATENT_ID",
    bp."TITLE",
    bp."ABSTRACT",
    bp."PUBLICATION_DATE",
    COALESCE(bc."BACKWARD_CITATIONS", 0)     AS "BACKWARD_CITATIONS",
    COALESCE(fc."FORWARD_CITATIONS_5YR", 0)  AS "FORWARD_CITATIONS_5YR"
FROM base_patents bp
LEFT JOIN backward_ct bc ON bp."PATENT_ID" = bc."PATENT_ID"
LEFT JOIN forward_ct  fc ON bp."PATENT_ID" = fc."PATENT_ID"
ORDER BY bp."PATENT_ID";