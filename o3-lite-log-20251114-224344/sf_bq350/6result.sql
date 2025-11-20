SELECT DISTINCT
       "id"              AS drug_id,
       "drugType"        AS drug_type,
       "hasBeenWithdrawn" AS withdrawn_status
FROM   OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE
WHERE  "isApproved" = TRUE
  AND  "blackBoxWarning" = TRUE
  AND  "drugType" IS NOT NULL
  AND (
        UPPER("name") IN ('KEYTRUDA', 'VIOXX', 'PREMARIN', 'HUMIRA')
     OR UPPER(TO_VARCHAR("tradeNames")) LIKE '%KEYTRUDA%'
     OR UPPER(TO_VARCHAR("tradeNames")) LIKE '%VIOXX%'
     OR UPPER(TO_VARCHAR("tradeNames")) LIKE '%PREMARIN%'
     OR UPPER(TO_VARCHAR("tradeNames")) LIKE '%HUMIRA%'
     OR UPPER(TO_VARCHAR("synonyms"))   LIKE '%KEYTRUDA%'
     OR UPPER(TO_VARCHAR("synonyms"))   LIKE '%VIOXX%'
     OR UPPER(TO_VARCHAR("synonyms"))   LIKE '%PREMARIN%'
     OR UPPER(TO_VARCHAR("synonyms"))   LIKE '%HUMIRA%'
      );