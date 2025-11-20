SELECT COUNT(*) AS "num_us_b2_patents_without_word_claim"
FROM "PATENTS"."PATENTS"."PUBLICATIONS"
WHERE "country_code" = 'US'
  AND UPPER("kind_code") = 'B2'                     -- US B2 grants
  AND "grant_date" BETWEEN 20080101 AND 20181231    -- granted between 2008-01-01 and 2018-12-31
  AND "claims_localized" IS NOT NULL
  AND "claims_localized" <> '[]'                    -- ensure claims text exists
  AND LOWER("claims_localized"::STRING) NOT LIKE '%claim%' ;  -- claims text does NOT contain the word 'claim'