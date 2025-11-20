SELECT
    p."publication_number",
    COUNT(*) AS "sea_backward_citation_count"
FROM PATENTS.PATENTS.PUBLICATIONS AS p,
     LATERAL FLATTEN(INPUT => p."citation") AS c
WHERE
    p."grant_date" BETWEEN 20100101 AND 20181231   -- patents granted from 2010-01-01 through 2018-12-31
    AND c.value:"category"::STRING = 'SEA'         -- keep only citations in the SEA category
GROUP BY
    p."publication_number"
ORDER BY
    p."publication_number";