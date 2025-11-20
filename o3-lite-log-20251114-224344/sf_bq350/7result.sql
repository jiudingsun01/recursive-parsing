SELECT DISTINCT
       m."id"                AS "drugId",
       m."drugType",
       m."hasBeenWithdrawn"  AS "withdrawalStatus"
FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE               m
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM.KNOWNDRUGSAGGREGATED   k
     ON m."id" = k."drugId"
WHERE m."isApproved"      = TRUE          -- approved drugs
  AND m."blackBoxWarning" = TRUE          -- with Black Box Warning
  AND m."drugType"        IS NOT NULL     -- known drug type
  AND (
        UPPER(k."prefName") IN ('KEYTRUDA','VIOXX','PREMARIN','HUMIRA')
     OR (k."tradeNames" IS NOT NULL AND LOWER(CAST(k."tradeNames" AS STRING)) LIKE ANY ('%keytruda%','%vioxx%','%premarin%','%humira%'))
     OR (k."synonyms"   IS NOT NULL AND LOWER(CAST(k."synonyms"   AS STRING)) LIKE ANY ('%keytruda%','%vioxx%','%premarin%','%humira%'))
  );