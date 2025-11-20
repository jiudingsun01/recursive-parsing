WITH granted_2010_2018 AS (
    -- 1)  All patents with a grant date between 2010-01-01 and 2018-12-31
    SELECT
        "publication_number",
        "citation"
    FROM PATENTS.PATENTS."PUBLICATIONS"
    WHERE "grant_date" BETWEEN 20100101 AND 20181231
),

sea_citation_count AS (
    -- 2)  Explode the citation array and keep only SEA-category backward citations
    SELECT
        g."publication_number",
        COUNT(*) AS sea_backward_citations
    FROM granted_2010_2018  AS g,
         LATERAL FLATTEN(input => g."citation") AS c
    WHERE c.value:"category"::string = 'SEA'          -- only SEA category
    GROUP BY g."publication_number"
)

-- 3)  Return the publication number and its SEA backward-citation count
SELECT
    "publication_number",
    sea_backward_citations
FROM sea_citation_count
ORDER BY sea_backward_citations DESC,
         "publication_number";