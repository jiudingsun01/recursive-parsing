SELECT 
    COUNT(*) AS NUM_US_B2_PATENTS_WITHOUT_WORD_CLAIM
FROM PATENTS.PATENTS.PUBLICATIONS
WHERE "country_code" = 'US'             -- U.S. patents only
  AND "kind_code"   = 'B2'              -- Granted patents (B2)
  AND "grant_date" BETWEEN 20080101     -- 1 Jan 2008
                      AND 20181231      -- 31 Dec 2018
  AND "claims_localized" IS NOT NULL    -- Must contain claims data
  AND REGEXP_LIKE(TO_VARCHAR("claims_localized"), '[A-Za-z]')   -- claims text not empty
  AND UPPER(TO_VARCHAR("claims_localized")) NOT LIKE '%CLAIM%'; -- does NOT contain the word "claim"