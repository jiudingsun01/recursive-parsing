SELECT DISTINCT
       m."id"               AS "drugId",
       m."drugType"         AS "drugType",
       m."hasBeenWithdrawn" AS "hasBeenWithdrawn"
FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE            m,
     LATERAL FLATTEN(INPUT => m."tradeNames":list,  OUTER => TRUE) AS tr,
     LATERAL FLATTEN(INPUT => m."synonyms":list,    OUTER => TRUE) AS syn
WHERE m."isApproved"       = TRUE
  AND m."blackBoxWarning"  = TRUE
  AND m."drugType"         IS NOT NULL
  AND (
        UPPER(m."name")                                                    IN ('KEYTRUDA', 'VIOXX', 'PREMARIN', 'HUMIRA')
     OR UPPER(m."id")                                                      IN ('KEYTRUDA', 'VIOXX', 'PREMARIN', 'HUMIRA')
     OR UPPER(COALESCE(tr.value:"element"::string, tr.value::string, ''))  IN ('KEYTRUDA', 'VIOXX', 'PREMARIN', 'HUMIRA')
     OR UPPER(COALESCE(syn.value:"element"::string, syn.value::string,'')) IN ('KEYTRUDA', 'VIOXX', 'PREMARIN', 'HUMIRA')
      );