/*  Top-5 patents, filed (or published) in the same year as US-9741766-B2,
    that share the largest number of 4-digit IPC codes with it                */

WITH target_pub AS (   -- focal patent with its key date
    SELECT
        "publication_number"                       AS pub_num,
        COALESCE(NULLIF("filing_date",0),"publication_date") AS date_num
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE "publication_number" = 'US-9741766-B2'
    LIMIT 1
),
target_year AS (       -- the calendar year of the focal patent
    SELECT FLOOR(date_num/10000) AS yr
    FROM   target_pub
),
target_ipc4 AS (       -- distinct 4-digit IPC codes of the focal patent
    SELECT DISTINCT
           SUBSTR(f.value:"code"::STRING,1,4) AS ipc4
    FROM   PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
           JOIN target_pub t
             ON p."publication_number" = t.pub_num,
           LATERAL FLATTEN(input => p."ipc") f
    WHERE  f.value:"code" IS NOT NULL
),
candidates AS (        -- patents from same year with IPC overlap counts
    SELECT
        p."publication_number",
        COUNT(DISTINCT SUBSTR(f.value:"code"::STRING,1,4)) AS overlap_cnt
    FROM   PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
           ,LATERAL FLATTEN(input => p."ipc") f
           ,target_year ty
    WHERE  FLOOR(COALESCE(NULLIF(p."filing_date",0), p."publication_date") / 10000) = ty.yr
      AND p."publication_number" <> (SELECT pub_num FROM target_pub)
      AND SUBSTR(f.value:"code"::STRING,1,4) IN (SELECT ipc4 FROM target_ipc4)
    GROUP  BY p."publication_number"
)
SELECT      "publication_number"
FROM        candidates
ORDER BY    overlap_cnt DESC, "publication_number"
LIMIT       5;