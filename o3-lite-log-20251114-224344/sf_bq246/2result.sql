WITH app AS (   /* U.S. patents that have a parsable application date */
    SELECT 
        a."patent_id",
        TRY_TO_DATE(a."date",'YYYY-MM-DD')  AS "app_date"
    FROM PATENTSVIEW.PATENTSVIEW."APPLICATION" a
    WHERE a."country" = 'US'
          AND TRY_TO_DATE(a."date",'YYYY-MM-DD') IS NOT NULL
),


cpc_focus AS (   /* restrict to patents in the desired CPC section (example: G)   */
    SELECT DISTINCT 
        c."patent_id"
    FROM PATENTSVIEW.PATENTSVIEW."CPC_CURRENT" c
    WHERE c."section_id" = 'G'              -- << adjust CPC scope if needed
),

candidates AS (  /* patents that satisfy both CPC and application-date criteria   */
    SELECT 
        app."patent_id",
        app."app_date"
    FROM app
    JOIN cpc_focus  ON cpc_focus."patent_id" = app."patent_id"
),

/* ----------  BACKWARD  (citations made by the patent)  ---------------------- */
backward AS (
    SELECT 
        cand."patent_id",
        COUNT(*) AS "backward_cnt"
    FROM PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" uc
    JOIN candidates          cand  ON cand."patent_id" = uc."patent_id"
    JOIN PATENTSVIEW.PATENTSVIEW."PATENT" cited
         ON cited."id" = uc."citation_id"   AND cited."country" = 'US'
    WHERE TRY_TO_DATE(cited."date",'YYYY-MM-DD') IS NOT NULL
      AND TRY_TO_DATE(cited."date",'YYYY-MM-DD') >= DATEADD(year,-1,cand."app_date")
      AND TRY_TO_DATE(cited."date",'YYYY-MM-DD') <  cand."app_date"
    GROUP BY cand."patent_id"
),

/* ----------  FORWARD  (citations received by the patent)  ------------------- */
forward_pairs AS (   /* raw pairs: our patent  <-  citing patent */
    SELECT 
        uc."citation_id"    AS "patent_id",          -- the patent being cited (our candidate)
        uc."patent_id"      AS "citing_patent_id"
    FROM PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" uc
    JOIN candidates cand  ON cand."patent_id" = uc."citation_id"
),

citing_dates AS (     /* bring in and parse dates of citing patents only once   */
    SELECT 
        p."id"                           AS "citing_patent_id",
        TRY_TO_DATE(p."date",'YYYY-MM-DD')   AS "citing_date"
    FROM PATENTSVIEW.PATENTSVIEW."PATENT" p
    WHERE p."country" = 'US'
      AND TRY_TO_DATE(p."date",'YYYY-MM-DD') IS NOT NULL
),

forward AS (
    SELECT
        cand."patent_id",
        COUNT(*)                                             AS "fwd_3yr_cnt",
        SUM( CASE 
                 WHEN cd."citing_date" <= DATEADD(year,1,cand."app_date") THEN 1
                 ELSE 0
             END )                                           AS "fwd_1yr_cnt"
    FROM forward_pairs fp
    JOIN candidates    cand ON cand."patent_id" = fp."patent_id"
    JOIN citing_dates  cd   ON cd."citing_patent_id" = fp."citing_patent_id"
    WHERE cd."citing_date" >= cand."app_date"
      AND cd."citing_date" <= DATEADD(year,3,cand."app_date")
    GROUP BY cand."patent_id"
)

/* ---------------------  FINAL SELECTION  ------------------------------------ */
SELECT 
    cand."patent_id",
    cand."app_date",
    b."backward_cnt",
    f."fwd_3yr_cnt"
FROM candidates cand
JOIN backward   b ON b."patent_id" = cand."patent_id"
JOIN forward    f ON f."patent_id" = cand."patent_id"
WHERE f."fwd_1yr_cnt" > 0              -- must have ≥1 forward citation in first year
ORDER BY b."backward_cnt" DESC         -- most backward citations first
LIMIT 1;