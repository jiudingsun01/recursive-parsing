WITH base AS (                                                            -- Patents of interest
    SELECT
        p."id"                                   AS PATENT_ID,
        p."title"                                AS TITLE,
        MIN(TRY_TO_DATE(a."date"))               AS APP_DATE,             -- earliest valid application date
        p."abstract"                             AS ABSTRACT_TEXT
    FROM
        PATENTSVIEW.PATENTSVIEW."PATENT"       p
        INNER JOIN PATENTSVIEW.PATENTSVIEW."APPLICATION"  a
            ON p."id" = a."patent_id"
        INNER JOIN PATENTSVIEW.PATENTSVIEW."CPC_CURRENT"  c
            ON p."id" = c."patent_id"
    WHERE
          (c."subsection_id" = 'C05' OR c."group_id" = 'A01G')   -- CPC filter
      AND TRY_TO_DATE(a."date") IS NOT NULL                      -- keep only valid dates
    GROUP BY
        p."id",
        p."title",
        p."abstract"
    HAVING
        APP_DATE IS NOT NULL                                     -- ensure we retained a valid date
),
backward_cte AS (                                                         -- citations MADE BY the patent
    SELECT
        uc."patent_id"                         AS PATENT_ID,
        COUNT(*)                              AS BACK_COUNT
    FROM
        PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" uc
        INNER JOIN base b ON uc."patent_id" = b.PATENT_ID
    WHERE
        TRY_TO_DATE(uc."date") BETWEEN DATEADD(month, -1, b.APP_DATE)
                                   AND     b.APP_DATE
    GROUP BY
        uc."patent_id"
),
fwd_cte AS (                                                              -- citations RECEIVED BY the patent
    SELECT
        uc."citation_id"                      AS PATENT_ID,
        COUNT(*)                              AS FWD_COUNT
    FROM
        PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" uc
        INNER JOIN base b ON uc."citation_id" = b.PATENT_ID
    WHERE
        TRY_TO_DATE(uc."date") BETWEEN b.APP_DATE
                                   AND DATEADD(month, 1, b.APP_DATE)
    GROUP BY
        uc."citation_id"
)
SELECT
    b.PATENT_ID,
    b.TITLE,
    b.APP_DATE,
    COALESCE(bw.BACK_COUNT, 0) AS BACKWARD_CITATIONS_1M,
    COALESCE(fw.FWD_COUNT, 0)  AS FORWARD_CITATIONS_1M,
    b.ABSTRACT_TEXT
FROM
    base b
    LEFT JOIN backward_cte bw ON b.PATENT_ID = bw.PATENT_ID
    LEFT JOIN fwd_cte     fw ON b.PATENT_ID = fw.PATENT_ID
WHERE
      COALESCE(bw.BACK_COUNT, 0) > 0
   OR COALESCE(fw.FWD_COUNT, 0)  > 0
ORDER BY
    b.APP_DATE;