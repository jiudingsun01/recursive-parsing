/* Count utility patents granted in 2010 that received exactly one
   distinct forward citation (by citing application number) within
   ten years after their own filing date.                          */

WITH target_patents AS (   -- utility patents granted in 2010
    SELECT
        "publication_number",
        "application_number",
        "filing_date",
        TO_DATE(TO_CHAR("filing_date"), 'YYYYMMDD') AS filing_dt
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "application_kind" = 'U'                 -- utility patents
      AND "grant_date" BETWEEN 20100101 AND 20101231
),
citing_to_cited AS (       -- each publication with its cited documents
    SELECT
        p."publication_number"                               AS citing_pub_no,
        p."application_number"                               AS citing_app_no,
        p."filing_date"                                      AS citing_filing_date,
        c.value:"publication_number"::TEXT                  AS cited_pub_no
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN(input => p."citation") c
    WHERE c.value:"publication_number" IS NOT NULL
),
forward_citations AS (     -- citations to target patents within 10 years
    SELECT DISTINCT
        t."publication_number"            AS target_pub_no,
        c.citing_app_no
    FROM target_patents t
    JOIN citing_to_cited c
      ON c.cited_pub_no = t."publication_number"
    WHERE TO_DATE(TO_CHAR(c.citing_filing_date), 'YYYYMMDD')
          BETWEEN t.filing_dt          -- on/after target filing
              AND DATEADD(year, 10, t.filing_dt)
      AND TO_DATE(TO_CHAR(c.citing_filing_date), 'YYYYMMDD') > t.filing_dt
),
citation_counts AS (       -- count distinct citing application numbers
    SELECT
        target_pub_no,
        COUNT(DISTINCT citing_app_no) AS cite_cnt
    FROM forward_citations
    GROUP BY target_pub_no
)

SELECT COUNT(*) AS num_util_patents_granted_2010_with_one_forward_citation
FROM citation_counts
WHERE cite_cnt = 1;