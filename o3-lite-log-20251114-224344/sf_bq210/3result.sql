SELECT 
    COUNT(*) AS "num_us_b2_patents_without_word_claim"
FROM PATENTS.PATENTS.PUBLICATIONS
WHERE "country_code" = 'US'
  AND "kind_code" = 'B2'
  AND "grant_date" BETWEEN 20080101 AND 20181231
  AND (
        COALESCE("claims_localized"::string, '') || COALESCE("claims_localized_html"::string, '')
      ) NOT ILIKE '%claim%';