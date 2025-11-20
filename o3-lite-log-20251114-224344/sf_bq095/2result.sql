SELECT DISTINCT
    COALESCE(k."prefName", m."name")          AS "drug_name",
    k."approvedSymbol"                        AS "target_approved_symbol",
    k."urls"                                  AS "clinical_trial_links"
FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.KNOWNDRUGSAGGREGATED k
JOIN OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE m
      ON k."drugId" = m."id"
WHERE k."diseaseId" = 'EFO_0007416'            -- Pancreatic endocrine carcinoma
  AND LOWER(k."status") LIKE 'completed%'      -- Trials with completed status
;