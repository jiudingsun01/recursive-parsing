SELECT
    p."publication_number",
    COUNT_IF(cit.value:"category"::STRING = 'SEA') AS "sea_backward_citation_count"
FROM PATENTS.PATENTS.PUBLICATIONS AS p
     LEFT JOIN LATERAL FLATTEN(input => p."citation", OUTER => TRUE) AS cit
WHERE p."grant_date" BETWEEN 20100101 AND 20181231       -- granted from 2010-01-01 to 2018-12-31
GROUP BY
    p."publication_number"
ORDER BY
    p."publication_number";