WITH filtered AS (
    /* 1.  Limit to U.S. utility-patent grants (kind_code = 'B2') 
           published between 1 June 2022 and 30 September 2022        */
    SELECT  
        p."publication_number",
        f.value:"code"::string  AS "ipc_code"
    FROM PATENTS.PATENTS.PUBLICATIONS  p,
         LATERAL FLATTEN(input => p."ipc") f
    WHERE p."country_code" = 'US'
      AND p."kind_code"     = 'B2'
      AND p."publication_date" BETWEEN 20220601 AND 20220930
),  
ipc4_counts AS (
    /* 2.  Count occurrences of every 4-digit IPC code per patent     */
    SELECT
        "publication_number",
        SUBSTR("ipc_code",1,4)            AS "ipc4",
        COUNT(*)                          AS "code_count"
    FROM filtered
    GROUP BY "publication_number", "ipc4"
),  
main_ipc4 AS (
    /* 3.  Keep the most-frequent IPC4 code(s) for each patent        */
    SELECT
        c1."publication_number",
        c1."ipc4"
    FROM ipc4_counts          c1
    JOIN ( SELECT "publication_number",
                  MAX("code_count") AS max_cnt
           FROM   ipc4_counts
           GROUP  BY "publication_number"
         )                     c2
      ON  c1."publication_number" = c2."publication_number"
     AND  c1."code_count"         = c2.max_cnt
),  
popular_ipc4 AS (
    /* 4.  Identify IPC4 codes that occur 10 + times as main code     */
    SELECT  "ipc4"
    FROM    main_ipc4
    GROUP BY "ipc4"
    HAVING  COUNT(*) >= 10
)
/* 5.  Return patents whose (tie-breaking) main IPC4 appears ≥ 10×    */
SELECT DISTINCT
       m."publication_number",
       m."ipc4"
FROM   main_ipc4   m
JOIN   popular_ipc4 p
  ON   m."ipc4" = p."ipc4"
ORDER BY
       m."ipc4",
       m."publication_number";