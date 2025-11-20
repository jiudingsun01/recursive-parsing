/* 1.  Gather an application (filing) date for every U.S. patent                           */
WITH "APP_DATES" AS (   
    SELECT  
        "patent_id",                         /* link to PATENT id      */
        MIN(TRY_TO_DATE("date"))  AS "app_date"   /* earliest filing date */
    FROM PATENTSVIEW.PATENTSVIEW."APPLICATION"
    GROUP BY "patent_id"
),

/* 2.  Back-ward citations made BY the focal patent within 1 year BEFORE its application  */
"BACKWARD_CTS" AS (
    SELECT  
        uc."patent_id",
        COUNT(*) AS "bw_cts_1yr"
    FROM PATENTSVIEW.PATENTSVIEW."USPATENTCITATION"  uc
    JOIN "APP_DATES" ap
         ON uc."patent_id" = ap."patent_id"
    WHERE uc."date" IS NOT NULL
      AND ap."app_date" IS NOT NULL
      AND TRY_TO_DATE(uc."date") >= DATEADD(year,-1, ap."app_date")
      AND TRY_TO_DATE(uc."date") <  ap."app_date"
    GROUP BY uc."patent_id"
),

/* 3.  Forward citations TO the focal patent                                             */
/*     – all that occur within 3 years after filing, */
/*       while also counting those inside the first year                                 */
"FORWARD_CTS" AS (
    SELECT  
        uc."citation_id"                    AS "patent_id",
        COUNT(*)                            AS "fw_cts_3yr",
        SUM( CASE WHEN citing."app_date" <= DATEADD(year, 1, orig."app_date")
                   THEN 1 ELSE 0 END )      AS "fw_cts_1yr"
    FROM PATENTSVIEW.PATENTSVIEW."USPATENTCITATION"  uc
    JOIN "APP_DATES"  citing
         ON uc."patent_id"   = citing."patent_id"      /* the citing (forward) patent */
    JOIN "APP_DATES"  orig
         ON uc."citation_id" = orig."patent_id"        /* the focal (cited) patent    */
    WHERE citing."app_date" IS NOT NULL
      AND orig."app_date"   IS NOT NULL
      AND citing."app_date" >  orig."app_date"
      AND citing."app_date" <= DATEADD(year, 3, orig."app_date")
    GROUP BY uc."citation_id"
),

/* 4.  Patents that satisfy both backward- and forward-citation conditions               */
"ELIGIBLE" AS (
    SELECT  
        bw."patent_id",
        bw."bw_cts_1yr",
        fw."fw_cts_3yr",
        fw."fw_cts_1yr"
    FROM "BACKWARD_CTS" bw
    JOIN "FORWARD_CTS" fw
      ON bw."patent_id" = fw."patent_id"
    WHERE bw."bw_cts_1yr" > 0          /* ≥1 backward citation within 1 year  */
      AND fw."fw_cts_1yr" > 0          /* ≥1 forward  citation within 1 year  */
),

/* 5.  Restrict to patents that belong to specific CPC groups                            */
"CPC_FILTERED" AS (
    SELECT  
        e."patent_id",
        e."bw_cts_1yr",
        e."fw_cts_3yr"
    FROM "ELIGIBLE"          e
    JOIN PATENTSVIEW.PATENTSVIEW."CPC_CURRENT" cc
      ON e."patent_id" = cc."patent_id"
    WHERE cc."group_id" IN ('G06F', 'H04L', 'C12N')     /* << chosen CPC categories */
)

/* 6.  Return the patent with the greatest number of backward citations                  */
SELECT  
    "patent_id",
    "bw_cts_1yr"       AS "backward_citations_within_1yr",
    "fw_cts_3yr"       AS "forward_citations_within_3yrs"
FROM "CPC_FILTERED"
ORDER BY "bw_cts_1yr" DESC
LIMIT 1;