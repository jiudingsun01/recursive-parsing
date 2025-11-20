/*  Top 100 longest independent patent claims – earliest publication per application  */

WITH claims AS (      -- all independent patent-claim word counts
    SELECT
        CAST("pat_no"   AS VARCHAR)  AS pat_no,
        CAST("claim_no" AS INTEGER)  AS claim_no,
        CAST("word_ct"  AS INTEGER)  AS word_ct
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS
    WHERE "ind_flg" = '1'

    UNION ALL

    SELECT
        CAST("pat_no"   AS VARCHAR),
        CAST("claim_no" AS INTEGER),
        CAST("word_ct"  AS INTEGER)
    FROM PATENTS_USPTO.USPTO_OCE_CLAIMS.PATENT_CLAIMS_STATS_2014
    WHERE "ind_flg" = '1'
),

/*  Map granted-patent publication records to their patent numbers          */
pub_grant AS (
    SELECT
        "publication_number",
        "application_number",
        SPLIT_PART("publication_number", '-', 2) AS pat_no
    FROM PATENTS_USPTO.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "kind_code" ILIKE 'B%'      -- granted publications
      AND "publication_number" IS NOT NULL
),

/*  Attach application numbers to each independent claim                   */
claims_with_app AS (
    SELECT
        c.pat_no,
        c.claim_no,
        c.word_ct,
        pg."application_number" AS application_number
    FROM claims    c
    JOIN pub_grant pg
      ON pg.pat_no = c.pat_no
),

/*  Earliest publication (any kind) for every application                   */
earliest_pub AS (
    SELECT
        "application_number",
        "publication_number",
        "publication_date",
        ROW_NUMBER() OVER (
            PARTITION BY "application_number"
            ORDER BY "publication_date"
        ) AS rn
    FROM PATENTS_USPTO.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "application_number" IS NOT NULL
      AND "publication_number" IS NOT NULL
      AND "publication_date"  IS NOT NULL
)

SELECT
    ep."publication_number"  AS earliest_publication_number,
    cwa.application_number,
    cwa.claim_no             AS claim_number,
    cwa.word_ct              AS word_count
FROM claims_with_app cwa
JOIN earliest_pub   ep
  ON ep."application_number" = cwa.application_number
WHERE ep.rn = 1                    -- only earliest publication per application
ORDER BY cwa.word_ct DESC
LIMIT 100;