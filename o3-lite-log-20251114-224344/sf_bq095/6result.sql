SELECT
    kd."prefName"                              AS "DRUG_NAME",
    kd."approvedSymbol"                        AS "TARGET_APPROVED_SYMBOL",
    f.value:"url"::STRING                      AS "CLINICAL_TRIAL_URL"
FROM  OPEN_TARGETS_PLATFORM_1.PLATFORM.KNOWNDRUGSAGGREGATED  kd,
      LATERAL FLATTEN(kd."urls":"list")                f
WHERE kd."diseaseId" = 'EFO_0007416'           -- pancreatic endocrine carcinoma
  AND kd."status" ILIKE 'Completed%'           -- completed clinical trials
ORDER BY
    kd."prefName",
    f.value:"url"::STRING;