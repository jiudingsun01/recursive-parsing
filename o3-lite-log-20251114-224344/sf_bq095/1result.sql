SELECT
    m."name"                                                   AS drug_name,
    k."approvedSymbol"                                         AS target_approved_symbol,
    LISTAGG(u.value:"element":"url"::string, ', ')             AS clinical_trial_links
FROM
    OPEN_TARGETS_PLATFORM_1.PLATFORM.KNOWNDRUGSAGGREGATED  k
JOIN
    OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE              m
      ON m."id" = k."drugId"
    , LATERAL FLATTEN(input => k."urls":"list")            u          -- extract individual URLs
WHERE
      k."diseaseId" = 'EFO_0007416'        -- pancreatic endocrine carcinoma
  AND k."status"    = 'Completed'          -- completed clinical trials
GROUP BY
    m."name",
    k."approvedSymbol";