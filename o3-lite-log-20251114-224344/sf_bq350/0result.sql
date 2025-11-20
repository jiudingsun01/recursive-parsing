SELECT
    "id"            AS "DRUG_ID",
    "drugType"      AS "DRUG_TYPE",
    "hasBeenWithdrawn" AS "WITHDRAWAL_STATUS"
FROM
    OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE
WHERE
    "isApproved" = TRUE
    AND "blackBoxWarning" = TRUE
    AND "drugType" IS NOT NULL
    AND (
            LOWER("name") IN ('keytruda','vioxx','premarin','humira')
         OR LOWER("tradeNames"::string) LIKE '%keytruda%'
         OR LOWER("tradeNames"::string) LIKE '%vioxx%'
         OR LOWER("tradeNames"::string) LIKE '%premarin%'
         OR LOWER("tradeNames"::string) LIKE '%humira%'
         OR LOWER("synonyms"::string)  LIKE '%keytruda%'
         OR LOWER("synonyms"::string)  LIKE '%vioxx%'
         OR LOWER("synonyms"::string)  LIKE '%premarin%'
         OR LOWER("synonyms"::string)  LIKE '%humira%'
        );