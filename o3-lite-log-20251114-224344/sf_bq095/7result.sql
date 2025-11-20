SELECT DISTINCT
    m."name"                                          AS "drug_name",
    k."approvedSymbol"                                AS "target_approved_symbol",
    k."urls"                                          AS "clinical_trial_links"
FROM OPEN_TARGETS_PLATFORM_1.PLATFORM."KNOWNDRUGSAGGREGATED" AS k
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM."MOLECULE"            AS m
  ON k."drugId" = m."id"
WHERE k."diseaseId" = 'EFO_0007416'          -- Pancreatic endocrine carcinoma
  AND UPPER(k."status") = 'COMPLETED';       -- Only completed clinical trials