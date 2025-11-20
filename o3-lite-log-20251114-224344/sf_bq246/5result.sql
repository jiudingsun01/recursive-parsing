WITH application_dates AS (   -- earliest valid U.S. application date for every patent
    SELECT
        "patent_id",
        MIN(TRY_TO_DATE("date")) AS "app_date"
    FROM PATENTSVIEW.PATENTSVIEW.APPLICATION
    WHERE "country" = 'US'
      AND TRY_TO_DATE("date") IS NOT NULL
    GROUP BY "patent_id"
),
/* backward citations made by the focal patent to patents applied for ≤ 1 year earlier */
backward_cits AS (
    SELECT
        uc."patent_id"                       AS "patent_id",
        COUNT(DISTINCT uc."citation_id")     AS "backward_cnt_1yr"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN application_dates cur   ON cur."patent_id"   = uc."patent_id"
    JOIN application_dates cited ON cited."patent_id" = uc."citation_id"
    WHERE cited."app_date" BETWEEN DATEADD(year,-1,cur."app_date") AND cur."app_date"
    GROUP BY uc."patent_id"
),
/* forward citations received from patents applied for ≤ 3 years later */
forward_cits_3yr AS (
    SELECT
        uc."citation_id"                     AS "patent_id",
        COUNT(DISTINCT uc."patent_id")       AS "forward_cnt_3yr"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN application_dates cited  ON cited."patent_id"  = uc."citation_id"
    JOIN application_dates citing ON citing."patent_id" = uc."patent_id"
    WHERE citing."app_date" BETWEEN cited."app_date" AND DATEADD(year,3,cited."app_date")
    GROUP BY uc."citation_id"
),
/* forward citations received within only the first year (eligibility) */
forward_cits_1yr AS (
    SELECT
        uc."citation_id"                     AS "patent_id",
        COUNT(DISTINCT uc."patent_id")       AS "forward_cnt_1yr"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN application_dates cited  ON cited."patent_id"  = uc."citation_id"
    JOIN application_dates citing ON citing."patent_id" = uc."patent_id"
    WHERE citing."app_date" BETWEEN cited."app_date" AND DATEADD(year,1,cited."app_date")
    GROUP BY uc."citation_id"
),
qualified AS (  -- patents meeting both backward and forward timing criteria
    SELECT
        bc."patent_id",
        bc."backward_cnt_1yr",
        fc3."forward_cnt_3yr"
    FROM backward_cits    bc
    JOIN forward_cits_1yr fc1 ON fc1."patent_id" = bc."patent_id"
    JOIN forward_cits_3yr fc3 ON fc3."patent_id" = bc."patent_id"
)
/* final result restricted to specific CPC categories */
SELECT
    q."patent_id",
    ad."app_date",
    q."backward_cnt_1yr"  AS "backward_citations_within_1yr",
    q."forward_cnt_3yr"   AS "forward_citations_within_3yr"
FROM qualified q
JOIN application_dates ad ON ad."patent_id" = q."patent_id"
JOIN PATENTSVIEW.PATENTSVIEW.CPC_CURRENT cpc
     ON cpc."patent_id" = q."patent_id"
WHERE cpc."group_id" IN ('G06F','G06Q')    -- specify desired CPC groups here
ORDER BY q."backward_cnt_1yr" DESC
LIMIT 1;