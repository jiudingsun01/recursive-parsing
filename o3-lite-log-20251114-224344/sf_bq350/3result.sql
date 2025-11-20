SELECT
    "id"               AS "drug_id",
    "drugType"         AS "drug_type",
    "hasBeenWithdrawn" AS "withdrawal_status"
FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE
WHERE
    "blackBoxWarning" = TRUE
    AND "isApproved"  = TRUE
    AND "drugType"    IS NOT NULL
    AND (
            UPPER("name") IN ('KEYTRUDA', 'VIOXX', 'PREMARIN', 'HUMIRA')
         OR UPPER("tradeNames"::STRING) LIKE '%KEYTRUDA%'
         OR UPPER("tradeNames"::STRING) LIKE '%VIOXX%'
         OR UPPER("tradeNames"::STRING) LIKE '%PREMARIN%'
         OR UPPER("tradeNames"::STRING) LIKE '%HUMIRA%'
        );