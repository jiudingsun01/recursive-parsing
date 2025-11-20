/* -------------------------------------------------------------
   Patents in CPC subsection C05 or group A01G with at least one
   backward citation (within 30 days BEFORE application) or one
   forward citation (within 30 days AFTER application)
   ------------------------------------------------------------- */
WITH application_dates AS (   /* earliest valid application date */
    SELECT
        ad."patent_id",
        MIN(ad.app_date) AS application_date
    FROM (
        SELECT
            "patent_id",
            TRY_TO_DATE("date",'YYYY-MM-DD') AS app_date
        FROM PATENTSVIEW.PATENTSVIEW.APPLICATION
    ) ad
    WHERE ad.app_date IS NOT NULL
    GROUP BY ad."patent_id"
),

/* backward citations (patents cited BY the focal patent) */
backward_1m AS (
    SELECT
        c1."patent_id"          AS patent_id,
        COUNT(*)                AS backward_cnt
    FROM (
        SELECT
            "patent_id",
            TRY_TO_DATE("date",'YYYY-MM-DD') AS cit_date
        FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION
    ) c1
    JOIN application_dates a
          ON a."patent_id" = c1."patent_id"
    WHERE c1.cit_date IS NOT NULL
      AND c1.cit_date BETWEEN DATEADD(day,-30, a.application_date)
                          AND DATEADD(day,-1,  a.application_date)
    GROUP BY c1."patent_id"
),

/* forward citations (later patents that cite the focal patent) */
forward_1m AS (
    SELECT
        c2."citation_id"        AS patent_id,
        COUNT(*)                AS forward_cnt
    FROM (
        SELECT
            "citation_id",
            TRY_TO_DATE("date",'YYYY-MM-DD') AS cit_date
        FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION
    ) c2
    JOIN application_dates a
          ON a."patent_id" = c2."citation_id"
    WHERE c2.cit_date IS NOT NULL
      AND c2.cit_date BETWEEN a.application_date
                          AND DATEADD(day,30, a.application_date)
    GROUP BY c2."citation_id"
),

/* patents in requested CPC categories */
cpc_keep AS (
    SELECT DISTINCT "patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT
    WHERE "subsection_id" = 'C05'
       OR "group_id"      = 'A01G'
)

SELECT
    p."id"                             AS patent_id,
    p."title",
    a.application_date,
    COALESCE(b.backward_cnt , 0)       AS backward_cites_1m_before_app,
    COALESCE(f.forward_cnt  , 0)       AS forward_cites_1m_after_app,
    p."abstract"
FROM PATENTSVIEW.PATENTSVIEW.PATENT      p
JOIN application_dates                   a  ON a."patent_id" = p."id"
JOIN cpc_keep                            ck ON ck."patent_id" = p."id"
LEFT JOIN backward_1m                    b  ON b.patent_id   = p."id"
LEFT JOIN forward_1m                     f  ON f.patent_id   = p."id"
WHERE COALESCE(b.backward_cnt,0) > 0
   OR COALESCE(f.forward_cnt ,0) > 0
ORDER BY a.application_date;