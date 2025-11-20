WITH pat_app AS (      -- application date for every U.S. patent
    SELECT 
        p."id"                               AS "patent_id",
        CAST(a."date" AS DATE)               AS "app_date"
    FROM PATENTSVIEW.PATENTSVIEW.PATENT      p
    JOIN PATENTSVIEW.PATENTSVIEW.APPLICATION a
          ON p."id" = a."patent_id"
    WHERE p."country" = 'US'
), 

cpc_patents AS (       -- restrict the search to the wanted CPC category(-ies)
    SELECT DISTINCT 
        pc."patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT pc
    WHERE pc."group_id" = 'G06F'             -- <<-- choose any CPC group(s) needed
), 

backward_1yr AS (      -- backward citations made ≤ 1 yr before the application date
    SELECT  
        uc."patent_id"                       AS "patent_id",
        COUNT(*)                             AS "backward_cnt_1yr"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN pat_app  pa    ON pa."patent_id"    = uc."patent_id"        -- the citing (current) patent
    JOIN pat_app  pb    ON pb."patent_id"    = uc."citation_id"      -- the cited (backward) patent
    WHERE pb."app_date" >= DATEADD(year,-1, pa."app_date")
      AND pb."app_date" <  pa."app_date"
    GROUP BY uc."patent_id"
), 

forward_1yr AS (       -- forward citations received ≤ 1 yr after the application date
    SELECT  
        uc."citation_id"                     AS "patent_id",
        COUNT(*)                             AS "forward_cnt_1yr"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN pat_app  pa    ON pa."patent_id"    = uc."citation_id"      -- the current (cited) patent
    JOIN pat_app  pf    ON pf."patent_id"    = uc."patent_id"        -- the citing (forward) patent
    WHERE pf."app_date" >= pa."app_date"
      AND pf."app_date" <  DATEADD(year, 1, pa."app_date")
    GROUP BY uc."citation_id"
), 

forward_3yr AS (       -- forward citations received ≤ 3 yrs after the application date
    SELECT  
        uc."citation_id"                     AS "patent_id",
        COUNT(*)                             AS "forward_cnt_3yr"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN pat_app  pa    ON pa."patent_id"    = uc."citation_id"
    JOIN pat_app  pf    ON pf."patent_id"    = uc."patent_id"
    WHERE pf."app_date" >= pa."app_date"
      AND pf."app_date" <  DATEADD(year, 3, pa."app_date")
    GROUP BY uc."citation_id"
) 

SELECT  
    pa."patent_id",
    b."backward_cnt_1yr"          AS "backward_citations_within_1yr_before_app",
    f3."forward_cnt_3yr"          AS "forward_citations_within_3yr_after_app"
FROM pat_app        pa
JOIN cpc_patents    cp  ON cp."patent_id" = pa."patent_id"
JOIN backward_1yr   b   ON b."patent_id"  = pa."patent_id"
JOIN forward_1yr    f1  ON f1."patent_id" = pa."patent_id"   -- ensures ≥1 forward citation in 1 yr
JOIN forward_3yr    f3  ON f3."patent_id" = pa."patent_id"
ORDER BY b."backward_cnt_1yr" DESC
LIMIT 1;