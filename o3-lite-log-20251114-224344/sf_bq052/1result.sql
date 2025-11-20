WITH APPLICATION_DATES AS (   -- earliest valid application date per patent
    SELECT
        "patent_id",
        MIN(TRY_TO_DATE("date",'YYYY-MM-DD')) AS "application_date"
    FROM PATENTSVIEW.PATENTSVIEW.APPLICATION
    GROUP BY "patent_id"
    HAVING MIN(TRY_TO_DATE("date",'YYYY-MM-DD')) IS NOT NULL
), ----------------------------------------------------------------------------
CPC_ALLOWED AS (               -- patents in required CPC categories
    SELECT DISTINCT "patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT
    WHERE "subsection_id" = 'C05'
       OR "group_id"      = 'A01G'
), ----------------------------------------------------------------------------
BACKWARD_CIT AS (              -- citations MADE BY the focal patent
    SELECT
        c."patent_id",
        COUNT(*) AS "backward_citations_1m_before"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION c
    JOIN APPLICATION_DATES      a ON a."patent_id" = c."patent_id"
    WHERE TRY_TO_DATE(c."date",'YYYY-MM-DD') IS NOT NULL
      AND TRY_TO_DATE(c."date",'YYYY-MM-DD')
            BETWEEN DATEADD(month,-1, a."application_date")
                    AND a."application_date"
    GROUP BY c."patent_id"
), ----------------------------------------------------------------------------
FORWARD_CIT AS (               -- citations RECEIVED BY the focal patent
    SELECT
        c."citation_id" AS "patent_id",
        COUNT(*)        AS "forward_citations_1m_after"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION c
    JOIN APPLICATION_DATES      a ON a."patent_id" = c."citation_id"
    WHERE TRY_TO_DATE(c."date",'YYYY-MM-DD') IS NOT NULL
      AND TRY_TO_DATE(c."date",'YYYY-MM-DD')
            BETWEEN a."application_date"
                    AND DATEADD(month,1, a."application_date")
    GROUP BY c."citation_id"
), ----------------------------------------------------------------------------
CORE AS (                      -- main patent info restricted by CPC list
    SELECT
        p."id"            AS "patent_id",
        p."title",
        a."application_date",
        p."abstract"
    FROM PATENTSVIEW.PATENTSVIEW.PATENT p
    JOIN APPLICATION_DATES           a ON a."patent_id" = p."id"
    JOIN CPC_ALLOWED                 ca ON ca."patent_id" = p."id"
)
SELECT
    c."patent_id",
    c."title",
    c."application_date",
    COALESCE(b."backward_citations_1m_before",0) AS "backward_citations_1m_before",
    COALESCE(f."forward_citations_1m_after",0)   AS "forward_citations_1m_after",
    c."abstract"
FROM      CORE           c
LEFT JOIN BACKWARD_CIT   b ON c."patent_id" = b."patent_id"
LEFT JOIN FORWARD_CIT    f ON c."patent_id" = f."patent_id"
WHERE COALESCE(b."backward_citations_1m_before",0) > 0
   OR COALESCE(f."forward_citations_1m_after",0)   > 0
ORDER BY c."application_date";