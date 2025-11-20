SELECT
    p."publication_number",
    COUNT(CASE WHEN f.value:"category"::STRING = 'SEA' THEN 1 END) AS "sea_backward_citations"
FROM PATENTS.PATENTS.PUBLICATIONS p,
     LATERAL FLATTEN(input => p."citation", outer => TRUE) f
WHERE p."grant_date" BETWEEN 20100101 AND 20181231
GROUP BY p."publication_number"
ORDER BY p."publication_number";