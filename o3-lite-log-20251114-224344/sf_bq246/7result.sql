/*  Top U.S. patent (limited to 1) that                         *
 *  • is classified in chosen CPC groups                        *
 *  • has ≥1 backward citation dated within 1 year BEFORE its    *
 *    application date                                           *
 *  • has ≥1 forward citation dated within 1 year AFTER its      *
 *    application date                                           *
 *  • returns count of forward citations within first 3 years    *
 *  • ordered by number of recent backward citations (desc).     */

WITH application_dates AS (          -- earliest U.S. application date
    SELECT
        "patent_id",
        MIN(TRY_TO_DATE("date")) AS "app_date"
    FROM PATENTSVIEW.PATENTSVIEW.APPLICATION
    GROUP BY "patent_id"
),

cpc_focus AS (                       -- restrict to selected CPC groups
    SELECT DISTINCT
        "patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT
    WHERE "group_id" IN ('G06F', 'H04L', 'G01N')          -- adjust as needed
),

backward_1yr AS (                    -- backward citations ≤1 yr before app date
    SELECT
        c."patent_id",
        COUNT(*) AS "back_1yr_cnt"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION c
    JOIN application_dates a
      ON a."patent_id" = c."patent_id"
    WHERE TRY_TO_DATE(c."date")
          BETWEEN DATEADD(year, -1, a."app_date")
              AND DATEADD(day, -1, a."app_date")
    GROUP BY c."patent_id"
),

forward_1yr AS (                     -- forward citations ≤1 yr after app date
    SELECT
        c."citation_id" AS "patent_id",
        COUNT(*)        AS "fwd_1yr_cnt"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION c   -- citing patent = c."patent_id"
    JOIN PATENTSVIEW.PATENTSVIEW.PATENT p
      ON p."id" = c."patent_id"                       -- date of citing patent
    JOIN application_dates a
      ON a."patent_id" = c."citation_id"              -- focal patent
    WHERE TRY_TO_DATE(p."date")
          BETWEEN a."app_date"
              AND DATEADD(year, 1, a."app_date")
    GROUP BY c."citation_id"
),

forward_3yr AS (                     -- forward citations ≤3 yrs after app date
    SELECT
        c."citation_id" AS "patent_id",
        COUNT(*)        AS "fwd_3yr_cnt"
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION c
    JOIN PATENTSVIEW.PATENTSVIEW.PATENT p
      ON p."id" = c."patent_id"
    JOIN application_dates a
      ON a."patent_id" = c."citation_id"
    WHERE TRY_TO_DATE(p."date")
          BETWEEN a."app_date"
              AND DATEADD(year, 3, a."app_date")
    GROUP BY c."citation_id"
)

/* ------------------------- final result ------------------------- */
SELECT
    a."patent_id",
    b."back_1yr_cnt"                          AS "recent_backward_cites",
    f1."fwd_1yr_cnt"                          AS "recent_forward_cites",
    COALESCE(f3."fwd_3yr_cnt", 0)             AS "forward_cites_first_3yrs"
FROM application_dates           a
JOIN cpc_focus                   c   ON c."patent_id"  = a."patent_id"
JOIN backward_1yr                b   ON b."patent_id"  = a."patent_id"
JOIN forward_1yr                 f1  ON f1."patent_id" = a."patent_id"
LEFT JOIN forward_3yr            f3  ON f3."patent_id" = a."patent_id"
ORDER BY b."back_1yr_cnt" DESC
LIMIT 1;