/*  Count SEA–category backward citations for patents whose grants were issued
    between 2010-01-01 and 2018-12-31 (inclusive).                                          */

WITH granted_2010_2018 AS (        -- 1.  keep only patents granted in 2010-2018
    SELECT
        "publication_number",
        "citation"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "grant_date" BETWEEN 20100101 AND 20181231
),

sea_cite_counts AS (               -- 2.  explode the JSON “citation” array & count SEA-type backward citations
    SELECT
        g."publication_number",
        COUNT(*) AS sea_backward_citations
    FROM granted_2010_2018 AS g,
         LATERAL FLATTEN(input => g."citation") f     -- expand each citation entry
    WHERE
        f.value:"category"::string = 'SEA'            -- keep SEA-category only
        /* if a “direction” field exists, keep only backward ones; 
           if not present, all SEA entries are assumed backward              */
        AND (f.value:"direction" IS NULL 
             OR LOWER(f.value:"direction"::string) = 'backward')
    GROUP BY g."publication_number"
)

SELECT                              -- 3.  return publication number & SEA backward-citation count
    g."publication_number",
    COALESCE(s.sea_backward_citations, 0) AS "sea_backward_citations"
FROM granted_2010_2018 AS g
LEFT JOIN sea_cite_counts AS s
       ON g."publication_number" = s."publication_number"
ORDER BY g."publication_number";