SELECT
    pub."publication_number",
    SUM( IFF( f.value:"category"::STRING = 'SEA', 1, 0 ) ) AS "sea_backward_citation_count"
FROM
    PATENTS.PATENTS.PUBLICATIONS AS pub,
    LATERAL FLATTEN( INPUT => pub."citation", OUTER => TRUE ) AS f
WHERE
    pub."grant_date" BETWEEN 20100101 AND 20181231
GROUP BY
    pub."publication_number"
ORDER BY
    pub."publication_number";