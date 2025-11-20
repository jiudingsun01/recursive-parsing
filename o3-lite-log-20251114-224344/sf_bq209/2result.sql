/*  Count of utility patents granted in 2010 that received
    exactly ONE forward citation (distinct citing application number)
    made within 10 years from their own filing date.
*/

WITH target_patents AS (         -- utility patents granted in 2010
    SELECT
        p."publication_number",
        p."application_number",
        TRY_TO_DATE(TO_VARCHAR(p."filing_date"), 'YYYYMMDD')  AS filing_dt
    FROM PATENTS.PATENTS.PUBLICATIONS p
    WHERE p."application_kind" = 'A'                                                -- utility patents
      AND TRY_TO_DATE(TO_VARCHAR(p."grant_date"),  'YYYYMMDD')
          BETWEEN '2010-01-01' AND '2010-12-31'                                     -- granted in 2010
      AND TRY_TO_DATE(TO_VARCHAR(p."filing_date"), 'YYYYMMDD') IS NOT NULL
),                                                                                 
                                                                                    
citing_publications AS (        -- only publications that can possibly supply a forward citation
    SELECT
        p2."application_number"                            AS citing_applnum,
        TRY_TO_DATE(TO_VARCHAR(p2."publication_date"), 'YYYYMMDD') AS citing_pub_dt,
        f.value:"publication_number"::STRING               AS cited_pubnum,
        f.value:"application_number" ::STRING              AS cited_applnum
    FROM PATENTS.PATENTS.PUBLICATIONS p2,
         LATERAL FLATTEN(INPUT => p2."citation") f
    WHERE p2."citation" IS NOT NULL
      AND p2."publication_date" BETWEEN 19900101 AND 20201231      -- restrict to reasonable window
      AND TRY_TO_DATE(TO_VARCHAR(p2."publication_date"), 'YYYYMMDD') IS NOT NULL
),                                                                                 
                                                                                    
forward_citations AS (          -- keep only citations that match a target patent and fall in its 10-yr window
    SELECT
        t."publication_number"      AS target_pubnum,
        t."application_number"      AS target_applnum,
        c.citing_applnum
    FROM target_patents t
    JOIN citing_publications c
      ON  ( LOWER(c.cited_pubnum)  = LOWER(t."publication_number")
         OR LOWER(c.cited_applnum) = LOWER(t."application_number") )
    WHERE c.citing_pub_dt >= t.filing_dt
      AND c.citing_pub_dt <  DATEADD(YEAR, 10, t.filing_dt)          -- within 10-year window
),                                                                                 
                                                                                    
citation_counts AS (            -- patents that received exactly one distinct forward citation
    SELECT
        target_pubnum,
        COUNT(DISTINCT citing_applnum) AS cite_cnt
    FROM forward_citations
    GROUP BY target_pubnum
    HAVING cite_cnt = 1
)                                                                                  

SELECT COUNT(*) AS num_patents_with_one_forward_cite
FROM target_patents t
JOIN citation_counts c
  ON t."publication_number" = c.target_pubnum;