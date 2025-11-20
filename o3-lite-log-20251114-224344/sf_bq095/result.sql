WITH trials AS (
    SELECT
        k."prefName"                                 AS "drug_name",
        k."approvedSymbol"                           AS "target_approved_symbol",
        fv.value:"element":"url"::string              AS "clinical_trial_link"
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.KNOWNDRUGSAGGREGATED k,
         LATERAL FLATTEN(input => k."urls", path => 'list') fv
    WHERE k."diseaseId" = 'EFO_0007416'          -- Pancreatic endocrine carcinoma
      AND LOWER(k."status") = 'completed'        -- Completed clinical trials
      AND fv.value:"element":"url" IS NOT NULL   -- keep only records with a URL
)
SELECT
    "drug_name",
    "target_approved_symbol",
    LISTAGG(DISTINCT "clinical_trial_link", '; ') AS "clinical_trial_links"
FROM trials
GROUP BY
    "drug_name",
    "target_approved_symbol"
ORDER BY
    "drug_name";