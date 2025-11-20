WITH CLAIMS_AS_SOURCE AS (
    /* 1. Gather independent claim statistics from both stats tables */
    SELECT  
        TO_NUMBER("word_ct")             AS word_ct,
        "claim_no"                       AS claim_no,
        "appl_id"                        AS appl_id,
        "pat_no"                         AS pat_no
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS
    WHERE "ind_flg" = '1'
          AND "word_ct" IS NOT NULL
          AND "pat_no" IS NOT NULL
          AND "pat_no" <> ''

    UNION ALL

    SELECT  
        TO_NUMBER("word_ct")             AS word_ct,
        "claim_no"                       AS claim_no,
        "appl_id"                        AS appl_id,
        "pat_no"                         AS pat_no
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS_2014
    WHERE "ind_flg" = '1'
          AND "word_ct" IS NOT NULL
          AND "pat_no" IS NOT NULL
          AND "pat_no" <> ''
),

MATCH_UNION AS (
    /* 2. Combine the two MATCH tables to map patents to publication numbers */
    SELECT  
        "pat_no"               AS pat_no,
        "publication_number"   AS publication_number
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.MATCH

    UNION ALL

    SELECT  
        "pat_no"               AS pat_no,
        "publication_number"   AS publication_number
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.MATCH_2014
),

PUBS_WITH_APP AS (
    /* 3. Prepare publication table with numeric application id */
    SELECT  
        REGEXP_REPLACE("application_number_formatted", '[^0-9]', '') AS appl_id,
        "publication_number"                                          AS publication_number,
        "publication_date"                                            AS publication_date
    FROM PATENTS_USPTO.PATENTS.PUBLICATIONS
    WHERE "application_number_formatted" IS NOT NULL
),

EARLIEST_PUB_PER_APP AS (
    /* 4. Keep only the earliest publication per application */
    SELECT  appl_id,
            publication_number,
            publication_date
    FROM (
        SELECT  
            appl_id,
            publication_number,
            publication_date,
            ROW_NUMBER() OVER (PARTITION BY appl_id ORDER BY publication_date ASC) AS rn
        FROM PUBS_WITH_APP
    )
    WHERE rn = 1
),

CLAIMS_WITH_PUB AS (
    /* 5. Attach publication numbers to claims through MATCH table and keep earliest pub per app */
    SELECT  
        c.word_ct,
        c.claim_no,
        c.appl_id,
        ep.publication_number
    FROM CLAIMS_AS_SOURCE   c
    JOIN MATCH_UNION        m  ON c.pat_no = m.pat_no
    JOIN EARLIEST_PUB_PER_APP ep ON c.appl_id = ep.appl_id
                                 AND m.publication_number = ep.publication_number
)

-- 6. Select the top 100 independent claims by word count with earliest publication
SELECT  
    publication_number      AS "PUBLICATION_NUMBER",
    appl_id                 AS "APPLICATION_NUMBER",
    claim_no                AS "CLAIM_NUMBER",
    word_ct                 AS "WORD_COUNT"
FROM CLAIMS_WITH_PUB
ORDER BY word_ct DESC
LIMIT 100;