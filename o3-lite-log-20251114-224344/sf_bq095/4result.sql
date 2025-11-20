SELECT DISTINCT
    m."name"                                           AS drug_name,
    k."approvedSymbol"                                 AS target_approved_symbol,
    url.value:"url"::string                            AS clinical_trial_url
FROM  OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE               AS m
JOIN  OPEN_TARGETS_PLATFORM_1.PLATFORM.KNOWNDRUGSAGGREGATED    AS k
      ON m."id" = k."drugId"
     ,LATERAL FLATTEN(input => k."urls":list)                  AS url
WHERE k."diseaseId" = 'EFO_0007416'          -- Pancreatic endocrine carcinoma
  AND k."status" ILIKE '%completed%'          -- completed clinical trials
ORDER BY
    drug_name,
    clinical_trial_url;