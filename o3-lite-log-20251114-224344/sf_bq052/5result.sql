WITH cpc_filter AS (                      -- patents in the required CPC categories
    SELECT DISTINCT "patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT
    WHERE "subsection_id" = 'C05'
       OR "group_id"      = 'A01G'
),

app_dates AS (                            -- earliest valid application date for each patent
    SELECT  "patent_id",
            MIN("app_date")  AS "app_date"
    FROM   (
            SELECT  "patent_id",
                    TRY_TO_DATE("date") AS "app_date"
            FROM    PATENTSVIEW.PATENTSVIEW.APPLICATION
           ) t
    WHERE  "app_date" IS NOT NULL
    GROUP BY "patent_id"
),

backward AS (                             -- backward citations ≤ 1 month BEFORE application
    SELECT  u."patent_id",
            COUNT(DISTINCT u."citation_id") AS "backward_ct"
    FROM    PATENTSVIEW.PATENTSVIEW.USPATENTCITATION u
            JOIN app_dates cur     ON cur."patent_id"   = u."patent_id"
            JOIN app_dates cited   ON cited."patent_id" = u."citation_id"
    WHERE   cited."app_date" BETWEEN DATEADD(month, -1, cur."app_date")
                                  AND cur."app_date"
    GROUP BY u."patent_id"
),

forward AS (                              -- forward citations ≤ 1 month AFTER application
    SELECT  u."citation_id" AS "patent_id",
            COUNT(DISTINCT u."patent_id")  AS "forward_ct"
    FROM    PATENTSVIEW.PATENTSVIEW.USPATENTCITATION u
            JOIN app_dates focal  ON focal."patent_id"  = u."citation_id"
            JOIN app_dates citing ON citing."patent_id" = u."patent_id"
    WHERE   citing."app_date" BETWEEN focal."app_date"
                                  AND DATEADD(month, 1, focal."app_date")
    GROUP BY u."citation_id"
)

SELECT  p."id"                                       AS "patent_id",
        p."title",
        TO_CHAR(a."app_date", 'YYYY-MM-DD')          AS "application_date",
        COALESCE(b."backward_ct", 0)                 AS "backward_citations_1m_before_app",
        COALESCE(f."forward_ct", 0)                  AS "forward_citations_1m_after_app",
        p."abstract"
FROM    PATENTSVIEW.PATENTSVIEW.PATENT p
        JOIN cpc_filter  cf ON cf."patent_id" = p."id"
        JOIN app_dates   a  ON a."patent_id"  = p."id"
        LEFT JOIN backward b ON b."patent_id" = p."id"
        LEFT JOIN forward  f ON f."patent_id" = p."id"
WHERE   COALESCE(b."backward_ct",0) > 0
     OR COALESCE(f."forward_ct",0) > 0
ORDER BY a."app_date";