WITH cpc_patents AS (                     -- patents in requested CPC classes
    SELECT DISTINCT
           c."patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT c
    WHERE c."subsection_id" = 'C05'
       OR c."group_id"      = 'A01G'
),
app_dates AS (                            -- first valid application date for each patent
    SELECT
        a."patent_id",
        MIN(a."dt") AS "app_date"
    FROM (
        SELECT 
            "patent_id",
            TRY_TO_DATE("date") AS "dt"
        FROM PATENTSVIEW.PATENTSVIEW.APPLICATION
    ) a
    WHERE a."dt" IS NOT NULL
    GROUP BY a."patent_id"
),
backward AS (                             -- citations made by the patent within 1 month before its application
    SELECT
        ad."patent_id",
        COUNT(*) AS "backward_cnt"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN app_dates ad
         ON uc."patent_id" = ad."patent_id"
    WHERE TRY_TO_DATE(uc."date") IS NOT NULL
      AND TRY_TO_DATE(uc."date")
            BETWEEN DATEADD(month,-1, ad."app_date")
                AND ad."app_date"
    GROUP BY ad."patent_id"
),
forward AS (                              -- citations received by the patent within 1 month after its application
    SELECT
        ad_target."patent_id",
        COUNT(*) AS "forward_cnt"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN app_dates ad_target   ON uc."citation_id" = ad_target."patent_id"      -- cited patent (ours)
    JOIN app_dates ad_citing   ON uc."patent_id"   = ad_citing."patent_id"      -- citing patent
    WHERE ad_citing."app_date"
            BETWEEN ad_target."app_date"
                AND DATEADD(month, 1, ad_target."app_date")
    GROUP BY ad_target."patent_id"
),
patent_counts AS (                        -- merge counts, require at least one citation
    SELECT
        cp."patent_id",
        COALESCE(b."backward_cnt",0) AS "backward_cnt",
        COALESCE(f."forward_cnt",0)  AS "forward_cnt"
    FROM cpc_patents cp
    LEFT JOIN backward b ON cp."patent_id" = b."patent_id"
    LEFT JOIN forward  f ON cp."patent_id" = f."patent_id"
    WHERE COALESCE(b."backward_cnt",0) > 0
       OR COALESCE(f."forward_cnt",0)  > 0
)
SELECT
    pc."patent_id",
    p."title",
    ad."app_date"           AS "application_date",
    pc."backward_cnt",
    pc."forward_cnt",
    p."abstract"
FROM patent_counts pc
JOIN PATENTSVIEW.PATENTSVIEW.PATENT p  ON p."id"         = pc."patent_id"
JOIN app_dates ad                       ON ad."patent_id"= pc."patent_id"
ORDER BY ad."app_date";