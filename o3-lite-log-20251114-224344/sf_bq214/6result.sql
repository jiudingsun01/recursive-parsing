/*  Find the U.S. B2-kind utility patent granted 2010-2014 that receives the
    greatest number of forward citations coming from patents filed within
    30 days after its own filing date. Then, using Google’s pre-computed
    similarity list, select the most-similar patent that was filed in the
    same calendar year.                                               */

WITH US_B2_PATENTS AS (               -- U.S. B2 patents, grant 2010-2014
    SELECT
        "publication_number",
        TRY_TO_DATE("filing_date"::STRING , 'YYYYMMDD')  AS filing_dt
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "kind_code"    = 'B2'
      AND TRY_TO_DATE("grant_date"::STRING,'YYYYMMDD')
            BETWEEN '2010-01-01' AND '2014-12-31'
      AND TRY_TO_DATE("filing_date"::STRING,'YYYYMMDD') IS NOT NULL
),

CITATIONS_EXPANDED AS (               -- explode citation arrays
    SELECT
        p."publication_number"                                        AS citing_pub,
        TRY_TO_DATE(p."filing_date"::STRING,'YYYYMMDD')               AS citing_filing_dt,
        c.value:"publication_number"::STRING                          AS cited_pub
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p,
         LATERAL FLATTEN(input => p."citation")  c
    WHERE TRY_TO_DATE(p."filing_date"::STRING,'YYYYMMDD') IS NOT NULL
      AND c.value:"publication_number" IS NOT NULL
),

FORWARD_CIT AS (                      -- forward citations ≤ 30 days
    SELECT
        u."publication_number"                   AS cited_pub,
        COUNT(DISTINCT ce.citing_pub)            AS fwd_cit_within_month
    FROM US_B2_PATENTS u
    LEFT JOIN CITATIONS_EXPANDED ce
           ON  ce.cited_pub = u."publication_number"
           AND ce.citing_filing_dt BETWEEN u.filing_dt
                                       AND DATEADD(day,30,u.filing_dt)
    GROUP BY u."publication_number"
),

TOP_PAT AS (                          -- pick patent with max such cites
    SELECT
        u."publication_number",
        u.filing_dt,
        COALESCE(fc.fwd_cit_within_month,0) AS fwd_cit_within_month
    FROM US_B2_PATENTS u
    LEFT JOIN FORWARD_CIT fc
           ON fc.cited_pub = u."publication_number"
    ORDER BY COALESCE(fc.fwd_cit_within_month,0) DESC,
             u."publication_number"
    LIMIT 1
),

SIMILAR_IN_YEAR AS (                  -- most-similar patent, same filing year
    SELECT
        s.value:"publication_number"::STRING  AS similar_pub
    FROM TOP_PAT tp
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB ae
         ON ae."publication_number" = tp."publication_number"
    ,    LATERAL FLATTEN(input => ae."similar") s
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p2
         ON p2."publication_number" = s.value:"publication_number"::STRING
    WHERE TRY_TO_DATE(p2."filing_date"::STRING,'YYYYMMDD') IS NOT NULL
      AND EXTRACT(year FROM TRY_TO_DATE(p2."filing_date"::STRING,'YYYYMMDD'))
          = EXTRACT(year FROM tp.filing_dt)
    ORDER BY s.index       -- array order: most similar first
    LIMIT 1
)

SELECT
    tp."publication_number"        AS "top_publication_number",
    tp.fwd_cit_within_month        AS "forward_citations_within_month",
    si.similar_pub                 AS "most_similar_publication_number"
FROM TOP_PAT tp
LEFT JOIN SIMILAR_IN_YEAR si ON 1=1;