/* 1. Safely read application dates (ignore malformed dates such as ‘YYYY-MM-00’) */
WITH application_dates AS (
    SELECT
        "patent_id",
        MIN(TRY_TO_DATE("date")) AS "app_date"
    FROM PATENTSVIEW.PATENTSVIEW.APPLICATION
    WHERE TRY_TO_DATE("date") IS NOT NULL
    GROUP BY "patent_id"
),

/* 2. Patents that have CPC subsection C05 or group A01G */
cpc_patents AS (
    SELECT DISTINCT "patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT
    WHERE "subsection_id" = 'C05'
       OR "group_id"      = 'A01G'
),

/* 3. Basic patent information for the selected CPC patents with valid app date */
patent_base AS (
    SELECT
        p."id"          AS "patent_id",
        p."title"       AS "title",
        p."abstract"    AS "abstract",
        ad."app_date"   AS "application_date"
    FROM PATENTSVIEW.PATENTSVIEW.PATENT  p
    JOIN application_dates               ad  ON ad."patent_id" = p."id"
    JOIN cpc_patents                     cp  ON cp."patent_id" = p."id"
    WHERE ad."app_date" IS NOT NULL
),

/* 4. Backward citations: patents cited by the current patent within 1 month before its application date */
backward_ct AS (
    SELECT
        pb."patent_id",
        COUNT(DISTINCT uc."citation_id") AS "backward_cnt"
    FROM patent_base                                 pb
    JOIN PATENTSVIEW.PATENTSVIEW.USPATENTCITATION    uc
      ON uc."patent_id" = pb."patent_id"
    JOIN application_dates           ad_cited
      ON ad_cited."patent_id" = uc."citation_id"
    WHERE ad_cited."app_date" IS NOT NULL
      AND ad_cited."app_date" >= DATEADD(day,-30, pb."application_date")
      AND ad_cited."app_date" <  pb."application_date"
    GROUP BY pb."patent_id"
),

/* 5. Forward citations: patents that cite the current patent within 1 month after its application date */
forward_ct AS (
    SELECT
        pb."patent_id",
        COUNT(DISTINCT uc."patent_id") AS "forward_cnt"
    FROM patent_base                                 pb
    JOIN PATENTSVIEW.PATENTSVIEW.USPATENTCITATION    uc
      ON uc."citation_id" = pb."patent_id"
    JOIN application_dates           ad_citing
      ON ad_citing."patent_id" = uc."patent_id"
    WHERE ad_citing."app_date" IS NOT NULL
      AND ad_citing."app_date" >  pb."application_date"
      AND ad_citing."app_date" <= DATEADD(day,30, pb."application_date")
    GROUP BY pb."patent_id"
)

/* 6. Final result set */
SELECT
    pb."patent_id",
    pb."title",
    pb."application_date",
    COALESCE(bc."backward_cnt",0) AS "backward_citations_1m_before",
    COALESCE(fc."forward_cnt",0)  AS "forward_citations_1m_after",
    pb."abstract"
FROM patent_base pb
LEFT JOIN backward_ct bc ON bc."patent_id" = pb."patent_id"
LEFT JOIN forward_ct  fc ON fc."patent_id" = pb."patent_id"
WHERE COALESCE(bc."backward_cnt",0) > 0
   OR COALESCE(fc."forward_cnt",0) > 0
ORDER BY pb."application_date";