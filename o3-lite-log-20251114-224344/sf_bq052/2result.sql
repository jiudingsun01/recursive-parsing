WITH
/* 1.  Patents classified in CPC subsection C05 or CPC group A01G */
selected_patents AS (
    SELECT DISTINCT
           c."patent_id"
    FROM PATENTSVIEW.PATENTSVIEW.CPC_CURRENT c
    WHERE c."subsection_id" = 'C05'
       OR c."group_id"      = 'A01G'
),

/* 2.  Earliest (sanitized) application date for every patent              */
/*     Some application dates have day value “00”.  Replace “-00” with “-01” */
/*     before converting to DATE.                                          */
application_dates AS (
    SELECT
        a."patent_id",
        MIN(
            COALESCE(
                TRY_TO_DATE(a."date",'YYYY-MM-DD'),
                TRY_TO_DATE(REGEXP_REPLACE(a."date",'-00$','-01'),'YYYY-MM-DD')
            )
        ) AS app_date
    FROM PATENTSVIEW.PATENTSVIEW.APPLICATION a
    GROUP BY a."patent_id"
    HAVING app_date IS NOT NULL
),

/* 3.  Back-ward citations within 30 days BEFORE application date          */
backward_counts AS (
    SELECT
        uc."citation_id"               AS patent_id,
        COUNT(DISTINCT uc."patent_id") AS backward_citations_1m
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
         JOIN application_dates cur  ON cur."patent_id"  = uc."citation_id"
         JOIN application_dates cite ON cite."patent_id" = uc."patent_id"
    WHERE cite.app_date >= DATEADD(day,-30,cur.app_date)
      AND cite.app_date <  cur.app_date
    GROUP BY uc."citation_id"
),

/* 4.  Forward citations within 30 days AFTER application date             */
forward_counts AS (
    SELECT
        uc."citation_id"               AS patent_id,
        COUNT(DISTINCT uc."patent_id") AS forward_citations_1m
    FROM PATENTSVIEW.PATENTSVIEW.USPATENTCITATION uc
         JOIN application_dates cur  ON cur."patent_id"  = uc."citation_id"
         JOIN application_dates cite ON cite."patent_id" = uc."patent_id"
    WHERE cite.app_date >  cur.app_date
      AND cite.app_date <= DATEADD(day,30,cur.app_date)
    GROUP BY uc."citation_id"
)

/* 5.  Final result                                                        */
SELECT
    sp."patent_id",
    p."title",
    ad.app_date                             AS application_date,
    COALESCE(b.backward_citations_1m,0)     AS backward_citations_1m,
    COALESCE(f.forward_citations_1m,0)      AS forward_citations_1m,
    p."abstract"
FROM            selected_patents                       sp
JOIN            application_dates                      ad ON ad."patent_id" = sp."patent_id"
JOIN            PATENTSVIEW.PATENTSVIEW.PATENT         p  ON p."id"         = sp."patent_id"
LEFT JOIN       backward_counts                        b  ON b.patent_id    = sp."patent_id"
LEFT JOIN       forward_counts                         f  ON f.patent_id    = sp."patent_id"
WHERE  COALESCE(b.backward_citations_1m,0) > 0
    OR COALESCE(f.forward_citations_1m,0) > 0
ORDER BY ad.app_date;