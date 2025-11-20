SELECT
    m."id"                 AS "drugId",
    m."drugType",
    m."hasBeenWithdrawn"   AS "withdrawalStatus"
FROM
    OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE AS m
WHERE
    m."isApproved" = TRUE
    AND m."blackBoxWarning" = TRUE
    AND m."drugType" IS NOT NULL
    AND (
            UPPER(m."name") IN ('KEYTRUDA', 'VIOXX', 'PREMARIN', 'HUMIRA')
         OR TO_VARCHAR(m."tradeNames")  ILIKE ANY ('%KEYTRUDA%','%VIOXX%','%PREMARIN%','%HUMIRA%')
         OR TO_VARCHAR(m."synonyms")    ILIKE ANY ('%KEYTRUDA%','%VIOXX%','%PREMARIN%','%HUMIRA%')
        );