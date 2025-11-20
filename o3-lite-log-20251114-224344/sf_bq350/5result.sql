WITH approved_blackbox AS (  -- pre-filter approved drugs with Black Box Warnings
    SELECT *
    FROM OPEN_TARGETS_PLATFORM_1.PLATFORM.MOLECULE
    WHERE "isApproved" = TRUE
      AND "blackBoxWarning" = TRUE
), 
drug_list AS (               -- list of drugs of interest (lower-case)
    SELECT 'keytruda'  AS drug_name UNION ALL
    SELECT 'vioxx'                UNION ALL
    SELECT 'premarin'             UNION ALL
    SELECT 'humira'
)

/* 1. Match on the main molecule name */
SELECT DISTINCT
       m."id"          AS "drugId",
       m."drugType",
       m."hasBeenWithdrawn"
FROM   approved_blackbox        m
JOIN   drug_list                d
       ON LOWER(m."name") = d.drug_name

UNION

/* 2. Match on any of the trade names */
SELECT DISTINCT
       m."id"          AS "drugId",
       m."drugType",
       m."hasBeenWithdrawn"
FROM   approved_blackbox        m,
       LATERAL FLATTEN(INPUT => m."tradeNames":list) f,
       drug_list                d
WHERE  LOWER(f.value:"element"::STRING) = d.drug_name;