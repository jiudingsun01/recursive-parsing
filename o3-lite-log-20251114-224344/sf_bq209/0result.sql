WITH focal_patents AS (   -- utility patents granted in 2010
    SELECT
        p."publication_number",
        p."application_number",
        TRY_TO_DATE(p."filing_date"::STRING,'YYYYMMDD') AS filing_dt
    FROM PATENTS.PATENTS.PUBLICATIONS p
    WHERE p."grant_date" BETWEEN 20100101 AND 20101231   -- granted in 2010
      AND p."application_kind" = 'A'                    -- utility patents
      AND TRY_TO_DATE(p."filing_date"::STRING,'YYYYMMDD') IS NOT NULL
),
all_citations AS (        -- every citing→cited pair with valid dates
    SELECT  DISTINCT
            f.value:"publication_number"::STRING                      AS cited_pub,
            c."application_number"                                    AS citing_app_num,
            TRY_TO_DATE(c."filing_date"::STRING,'YYYYMMDD')           AS citing_filing_dt
    FROM    PATENTS.PATENTS.PUBLICATIONS c,
            LATERAL FLATTEN(INPUT => c."citation") f
    WHERE   f.value:"publication_number" IS NOT NULL
      AND   c."application_number" IS NOT NULL
      AND   TRY_TO_DATE(c."filing_date"::STRING,'YYYYMMDD') IS NOT NULL
)

SELECT COUNT(*) AS "num_patents_with_exactly_one_forward_citation"
FROM (
    SELECT  fp."publication_number"
    FROM    focal_patents fp
    LEFT JOIN all_citations ac
           ON ac.cited_pub = fp."publication_number"
          AND ac.citing_filing_dt  >  fp.filing_dt
          AND ac.citing_filing_dt <= DATEADD(year, 10, fp.filing_dt)
    GROUP BY fp."publication_number"
    HAVING  COUNT(DISTINCT ac.citing_app_num) = 1        -- exactly one forward citation
) AS filtered;