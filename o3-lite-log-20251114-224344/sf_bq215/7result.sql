WITH "citing_pubs" AS (   /* 1. US B2 patents granted 2015-2018                      */
    SELECT 
        "publication_number"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "kind_code"     = 'B2'
      AND "grant_date" BETWEEN 20150101 AND 20181231
),
"citations" AS (          /* 2. Their backward citations (publication numbers only)  */
    SELECT
        cp."publication_number"                            AS "citing_pub",
        ct.value:"publication_number"::string              AS "cited_pub"
    FROM PATENTS.PATENTS.PUBLICATIONS  cp
         ,LATERAL FLATTEN(input => cp."citation") ct
    WHERE cp."publication_number" IN (SELECT "publication_number" FROM "citing_pubs")
      AND ct.value:"publication_number" IS NOT NULL
),
"ipc_codes" AS (          /* 3. 4-digit IPC codes of the cited patents               */
    SELECT
        ci."citing_pub"                                    AS "publication_number",
        SUBSTR(ic.value:"code"::string,1,4)                AS "ipc4"
    FROM "citations"           ci
    JOIN PATENTS.PATENTS.PUBLICATIONS  p
         ON p."publication_number" = ci."cited_pub"
         ,LATERAL FLATTEN(input => p."ipc") ic
    WHERE ic.value:"code" IS NOT NULL
),
"ipc_counts" AS (         /* 4. Count occurrences of each IPC4 per citing patent     */
    SELECT
        "publication_number",
        "ipc4",
        COUNT(*) AS "cnt"
    FROM "ipc_codes"
    GROUP BY
        "publication_number","ipc4"
),
"orig_components" AS (    /* 5. Sum of squares and total counts                      */
    SELECT
        "publication_number",
        SUM("cnt" * "cnt") AS "sum_sq",
        SUM("cnt")         AS "total_cnt"
    FROM "ipc_counts"
    GROUP BY
        "publication_number"
),
"originality_scores" AS ( /* 6. Originality index                                    */
    SELECT
        "publication_number",
        1 - ("sum_sq" / ("total_cnt" * "total_cnt")) AS "originality"
    FROM "orig_components"
    WHERE "total_cnt" > 0
)
SELECT 
    "publication_number" AS "us_b2_patent_with_highest_originality",
    "originality"
FROM "originality_scores"
ORDER BY "originality" DESC, "publication_number"
LIMIT 1;