SELECT DISTINCT
    kd."prefName"      AS "DRUG_NAME",
    kd."approvedSymbol" AS "TARGET_APPROVED_SYMBOL",
    url.value:"url"::STRING AS "CLINICAL_TRIAL_URL"
FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.KNOWNDRUGSAGGREGATED kd,
     LATERAL FLATTEN(input => kd."urls":"list") url
WHERE kd."diseaseId" = 'EFO_0007416'         -- pancreatic endocrine carcinoma
  AND kd."status" = 'Completed'              -- completed clinical trials
ORDER BY kd."prefName", kd."approvedSymbol", "CLINICAL_TRIAL_URL";