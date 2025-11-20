/* 1-month backward & forward citation counts for patents in CPC C05 or A01G */
WITH app_dates AS (
    /* earliest valid application date for each patent */
    SELECT
        "patent_id",
        MIN(TRY_TO_DATE("date", 'YYYY-MM-DD')) AS appl_date
    FROM PATENTSVIEW.PATENTSVIEW."APPLICATION"
    WHERE TRY_TO_DATE("date", 'YYYY-MM-DD') IS NOT NULL
    GROUP BY "patent_id"
),
cpc_filter AS (
    /* patents that have CPC subsection C05 or group A01G */
    SELECT DISTINCT "patent_id"
    FROM PATENTSVIEW.PATENTSVIEW."CPC_CURRENT"
    WHERE "subsection_id" = 'C05'
       OR "group_id"      = 'A01G'
),
backward_cte AS (
    /* citations made WITHIN 1 month BEFORE the cited patent's application date */
    SELECT
        c."citation_id"                    AS cur_patent,
        COUNT(DISTINCT c."patent_id")      AS backward_cnt
    FROM PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" c
    JOIN app_dates ad_cur   ON ad_cur."patent_id" = c."citation_id"
    JOIN app_dates ad_citer ON ad_citer."patent_id" = c."patent_id"
    WHERE ad_citer.appl_date >= DATEADD(month, -1, ad_cur.appl_date)
      AND ad_citer.appl_date  <  ad_cur.appl_date
    GROUP BY c."citation_id"
),
forward_cte AS (
    /* citations made WITHIN 1 month AFTER the cited patent's application date */
    SELECT
        c."citation_id"                    AS cur_patent,
        COUNT(DISTINCT c."patent_id")      AS forward_cnt
    FROM PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" c
    JOIN app_dates ad_cur   ON ad_cur."patent_id" = c."citation_id"
    JOIN app_dates ad_citer ON ad_citer."patent_id" = c."patent_id"
    WHERE ad_citer.appl_date  >  ad_cur.appl_date
      AND ad_citer.appl_date <= DATEADD(month, 1, ad_cur.appl_date)
    GROUP BY c."citation_id"
)
SELECT
    p."id"                                AS patent_id,
    p."title",
    ad.appl_date                          AS application_date,
    COALESCE(b.backward_cnt, 0)           AS backward_citations_1m_before,
    COALESCE(f.forward_cnt , 0)           AS forward_citations_1m_after,
    p."abstract"
FROM PATENTSVIEW.PATENTSVIEW."PATENT" p
JOIN app_dates      ad  ON ad."patent_id" = p."id"
JOIN cpc_filter     cf  ON cf."patent_id" = p."id"
LEFT JOIN backward_cte b ON b.cur_patent  = p."id"
LEFT JOIN forward_cte f  ON f.cur_patent  = p."id"
WHERE p."country" = 'US'
  AND (COALESCE(b.backward_cnt,0) > 0 OR COALESCE(f.forward_cnt,0) > 0)
ORDER BY application_date;