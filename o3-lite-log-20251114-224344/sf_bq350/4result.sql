WITH base AS (
    SELECT *
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE
    WHERE "isApproved" = TRUE                 -- approved drugs only
      AND "blackBoxWarning" = TRUE            -- with Black Box Warning
      AND "drugType" IS NOT NULL              -- known drug type
), drug_names AS (                            -- gather all trade names and synonyms
    SELECT 
        b."id"            AS drug_id,
        b."drugType"      AS drug_type,
        b."hasBeenWithdrawn" AS has_been_withdrawn,
        UPPER(tn.value:"element"::string) AS drug_name
    FROM base b,
         LATERAL FLATTEN(input => b."tradeNames":"list") tn

    UNION ALL

    SELECT 
        b."id"            AS drug_id,
        b."drugType"      AS drug_type,
        b."hasBeenWithdrawn" AS has_been_withdrawn,
        UPPER(sn.value:"element"::string) AS drug_name
    FROM base b,
         LATERAL FLATTEN(input => b."synonyms":"list") sn
)
SELECT DISTINCT
       drug_id      AS "drugId",
       drug_type    AS "drugType",
       has_been_withdrawn AS "hasBeenWithdrawn"
FROM drug_names
WHERE drug_name IN ('KEYTRUDA','VIOXX','PREMARIN','HUMIRA')
ORDER BY "drugId";