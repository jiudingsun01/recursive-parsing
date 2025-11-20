WITH app_dates AS (     /* earliest VALID U.S. application date per patent */
    SELECT
        "patent_id",
        MIN(TRY_TO_DATE("date")) AS "app_date"
    FROM PATENTSVIEW.PATENTSVIEW.APPLICATION
    WHERE "country" = 'US'
      AND TRY_TO_DATE("date") IS NOT NULL
    GROUP BY "patent_id"
),

/* ----- BACKWARD CITATIONS: made within 1 year before application ----- */
backward_cites AS (
    SELECT
        u."patent_id"                       AS "patent_id",
        COUNT(DISTINCT u."citation_id")     AS "back_cnt_1yr"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION u
         JOIN app_dates cur    ON cur."patent_id"   = u."patent_id"
         JOIN app_dates cited  ON cited."patent_id" = u."citation_id"
    WHERE DATEDIFF('day', cited."app_date", cur."app_date") BETWEEN 0 AND 365
    GROUP BY u."patent_id"
),

/* ----- FORWARD CITATIONS: received within 1 year after application ----- */
forward_cites_1yr AS (
    SELECT
        u."citation_id"                    AS "patent_id",
        COUNT(DISTINCT u."patent_id")      AS "fwd_cnt_1yr"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION u
         JOIN app_dates target ON target."patent_id" = u."citation_id"
         JOIN app_dates citing ON citing."patent_id" = u."patent_id"
    WHERE DATEDIFF('day', target."app_date", citing."app_date") BETWEEN 0 AND 365
    GROUP BY u."citation_id"
),

/* ----- FORWARD CITATIONS: received within 3 years after application ----- */
forward_cites_3yr AS (
    SELECT
        u."citation_id"                    AS "patent_id",
        COUNT(DISTINCT u."patent_id")      AS "fwd_cnt_3yr"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION u
         JOIN app_dates target ON target."patent_id" = u."citation_id"
         JOIN app_dates citing ON citing."patent_id" = u."patent_id"
    WHERE DATEDIFF('day', target."app_date", citing."app_date") BETWEEN 0 AND 1095  -- 3*365
    GROUP BY u."citation_id"
),

/* ----- Restrict to patents in a specific CPC subsection (example: C08) ----- */
cpc_patents AS (
    SELECT DISTINCT "patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT
    WHERE "subsection_id" = 'C08'          -- adjust CPC filter here
)

/* ------------------- FINAL RESULT ------------------- */
SELECT
    p."id"                       AS "patent_id",
    b."back_cnt_1yr"             AS "backward_citations_within_1yr",
    f3."fwd_cnt_3yr"             AS "forward_citations_within_3yr"
FROM PATENTSVIEW.PATENTSVIEW.PATENT             p
     JOIN cpc_patents            cp  ON cp."patent_id" = p."id"
     JOIN backward_cites         b   ON b."patent_id"  = p."id"
     JOIN forward_cites_1yr      f1  ON f1."patent_id" = p."id"
     JOIN forward_cites_3yr      f3  ON f3."patent_id" = p."id"
WHERE p."country" = 'US'
ORDER BY b."back_cnt_1yr" DESC
LIMIT 1;