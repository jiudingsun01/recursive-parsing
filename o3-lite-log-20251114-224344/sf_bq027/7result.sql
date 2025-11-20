WITH granted_2010_2018 AS (
    -- 1.  Patents whose grants were issued between 2010-01-01 and 2018-12-31
    SELECT
        p."publication_number",
        p."citation"
    FROM PATENTS.PATENTS.PUBLICATIONS AS p
    WHERE p."grant_date" BETWEEN 20100101 AND 20181231
),
sea_citations AS (
    -- 2.  Keep only those citation entries that
    --     (a) are backward citations and
    --     (b) belong to the “SEA” category
    SELECT
        g."publication_number"
    FROM granted_2010_2018 AS g,
         LATERAL FLATTEN(input => g."citation") AS c
    WHERE
          (   UPPER( c.value:"category"::string ) = 'SEA'
           OR UPPER( c.value:"cited_by"::string ) = 'SEA'
           OR UPPER( c.value:"citedBy"::string ) = 'SEA'
          )
      AND (   COALESCE( UPPER( c.value:"direction"::string ), 'BACKWARD') = 'BACKWARD' )
)
-- 3.  Count SEA backward citations per publication
SELECT
    "publication_number",
    COUNT(*) AS "sea_backward_citation_count"
FROM sea_citations
GROUP BY "publication_number"
ORDER BY "sea_backward_citation_count" DESC;