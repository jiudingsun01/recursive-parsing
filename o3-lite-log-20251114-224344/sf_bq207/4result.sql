/*  TOP-100 longest independent claims (by word count) together with their
    earliest U.S. publication numbers
*/
WITH indep_top AS (                       -- 1) longest independent claims
    SELECT *
    FROM (
        SELECT 
            "pat_no",
            "appl_id",
            "claim_no",
            CAST("word_ct" AS INTEGER)      AS word_ct
        FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS
        WHERE "ind_flg" = '1'

        UNION ALL

        SELECT
            "pat_no",
            "appl_id",
            "claim_no",
            CAST("word_ct" AS INTEGER)      AS word_ct
        FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS_2014
        WHERE "ind_flg" = '1'
    )
    ORDER BY word_ct DESC                  -- keep a generous slice so we do not
    LIMIT 20000                            -- miss any of the final Top-100
),

us_publications AS (                       -- 2) U.S. publications + digits key
    SELECT
        "publication_number",
        "publication_date",
        REGEXP_REPLACE(
            COALESCE("application_number_formatted", "application_number", ''),
            '[^0-9]', ''
        )                                   AS appl_digits
    FROM PATENTS_USPTO.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
),

earliest_pub AS (                          -- 3) join & pick earliest per app_id
    SELECT
        it."appl_id",
        it."claim_no",
        it.word_ct,
        up."publication_number",
        ROW_NUMBER() OVER (
            PARTITION BY it."appl_id"
            ORDER BY up."publication_date" ASC NULLS LAST
        )                                   AS rn
    FROM indep_top      AS it
    JOIN us_publications AS up
          ON up.appl_digits = it."appl_id"
)

SELECT
    "publication_number",
    "appl_id"         AS "application_number",
    "claim_no",
    word_ct
FROM earliest_pub
WHERE rn = 1                               -- earliest publication per application
ORDER BY word_ct DESC
LIMIT 100;