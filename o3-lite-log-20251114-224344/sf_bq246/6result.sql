WITH valid_apps AS (           -- keep only parsable U.S. application dates
    SELECT
        "patent_id",
        TRY_TO_DATE("date")        AS "app_date"
    FROM PATENTSVIEW.PATENTSVIEW.APPLICATION
    WHERE "country" = 'US'
      AND TRY_TO_DATE("date") IS NOT NULL
),
app_dates AS (                  -- earliest application date per patent
    SELECT
        "patent_id",
        MIN("app_date") AS "app_date"
    FROM valid_apps
    GROUP BY "patent_id"
),
/* patents in a chosen CPC category (example: G06F) */
cpc_patents AS (
    SELECT DISTINCT
        "patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT
    WHERE "group_id" = 'G06F'
      AND "category" = 'inventional'
),
/* backward citations within 1 year BEFORE the focal patent’s app date */
backward_1yr AS (
    SELECT
        uc."patent_id",
        COUNT(*) AS "bwd_1yr_cnt"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN app_dates cur   ON cur."patent_id"   = uc."patent_id"
    JOIN app_dates cited ON cited."patent_id" = uc."citation_id"
    WHERE cited."app_date"
          BETWEEN DATEADD(year,-1,cur."app_date") AND cur."app_date"
    GROUP BY uc."patent_id"
),
/* forward citations within 1 year AFTER the focal patent’s app date */
forward_1yr AS (
    SELECT
        uc."citation_id" AS "patent_id",
        COUNT(*)         AS "fwd_1yr_cnt"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN app_dates focal  ON focal."patent_id" = uc."citation_id"
    JOIN app_dates citing ON citing."patent_id" = uc."patent_id"
    WHERE citing."app_date"
          BETWEEN focal."app_date" AND DATEADD(year,1,focal."app_date")
    GROUP BY uc."citation_id"
),
/* forward citations within 3 years AFTER the focal patent’s app date */
forward_3yr AS (
    SELECT
        uc."citation_id" AS "patent_id",
        COUNT(*)         AS "fwd_3yr_cnt"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
    JOIN app_dates focal  ON focal."patent_id" = uc."citation_id"
    JOIN app_dates citing ON citing."patent_id" = uc."patent_id"
    WHERE citing."app_date"
          BETWEEN focal."app_date" AND DATEADD(year,3,focal."app_date")
    GROUP BY uc."citation_id"
)
/* final selection: patents that have BOTH backward & forward citations */
SELECT
    p."id"                       AS "patent_id",
    b."bwd_1yr_cnt"              AS "backward_citations_1yr",
    f1."fwd_1yr_cnt"             AS "forward_citations_1yr",
    f3."fwd_3yr_cnt"             AS "forward_citations_3yr"
FROM PATENTSVIEW.PATENTSVIEW.PATENT p
JOIN cpc_patents cp  ON cp."patent_id" = p."id"
JOIN backward_1yr b  ON b."patent_id"  = p."id"
JOIN forward_1yr  f1 ON f1."patent_id" = p."id"
JOIN forward_3yr  f3 ON f3."patent_id" = p."id"
ORDER BY b."bwd_1yr_cnt" DESC
LIMIT 1;