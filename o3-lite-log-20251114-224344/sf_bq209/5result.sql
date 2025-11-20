WITH target_patents AS (   -- US utility patents granted in 2010
    SELECT
        "publication_number",
        "application_number",
        TRY_TO_DATE("filing_date"::STRING, 'YYYYMMDD') AS filing_dt
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code"    = 'US'
      AND "application_kind"= 'A'                       -- utility patents
      AND "grant_date"      BETWEEN 20100101 AND 20101231
      AND TRY_TO_DATE("filing_date"::STRING, 'YYYYMMDD') IS NOT NULL
), citations AS (          -- unpack every backward citation to build (citing → cited) pairs
    SELECT
        cit.value:"publication_number"::STRING                    AS cited_pub,
        citing."application_number"                               AS citing_app_no,
        TRY_TO_DATE(citing."filing_date"::STRING, 'YYYYMMDD')     AS citing_filing_dt
    FROM PATENTS.PATENTS.PUBLICATIONS        AS citing,
         LATERAL FLATTEN(input => citing."citation") AS cit
    WHERE cit.value:"publication_number" IS NOT NULL
      AND citing."application_number" IS NOT NULL
      AND TRY_TO_DATE(citing."filing_date"::STRING, 'YYYYMMDD') IS NOT NULL
), forward_citation_counts AS (   -- count distinct forward citations within 10-year window
    SELECT
        t."publication_number"                   AS target_pub,
        COUNT(DISTINCT c.citing_app_no)          AS fwd_cite_cnt
    FROM target_patents t
    LEFT JOIN citations c
           ON c.cited_pub = t."publication_number"
          AND c.citing_filing_dt BETWEEN t.filing_dt
                                     AND DATEADD(year, 10, t.filing_dt)
    GROUP BY t."publication_number"
)
SELECT COUNT(*) AS utility_patents_granted_2010_with_exactly_one_forward_citation
FROM forward_citation_counts
WHERE fwd_cite_cnt = 1;