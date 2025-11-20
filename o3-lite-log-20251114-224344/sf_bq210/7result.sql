WITH us_b2_grants AS (
    -- 1. Select U.S. B2 patents granted between 2008-01-01 and 2018-12-31 that have claims text
    SELECT
        "publication_number",
        "claims_localized"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "kind_code" = 'B2'
      AND "grant_date" BETWEEN 20080101 AND 20181231
      AND "claims_localized" IS NOT NULL
),
claims_per_pub AS (
    -- 2. Flatten the multilingual claims arrays into individual text strings
    SELECT
        g."publication_number",
        LOWER( (f.value:"text")::STRING ) AS claim_text
    FROM us_b2_grants g,
         LATERAL FLATTEN( INPUT => g."claims_localized" ) f
    WHERE f.value:"text" IS NOT NULL
),
pubs_without_word_claim AS (
    -- 3. Keep only those patents whose claims text never contains the word “claim”
    SELECT
        "publication_number"
    FROM claims_per_pub
    GROUP BY "publication_number"
    HAVING SUM( IFF( REGEXP_LIKE(claim_text, '\\bclaim\\b', 'i'), 1, 0 ) ) = 0
)
-- 4. Return the final count
SELECT COUNT(*) AS num_us_b2_patents_without_word_claim_in_claims
FROM   pubs_without_word_claim;