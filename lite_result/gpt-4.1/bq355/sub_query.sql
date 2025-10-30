WITH quinapril_related_concept_ids AS (
  SELECT descendant_concept_id AS drug_concept_id
  FROM `bigquery-public-data.cms_synthetic_patient_data_omop.concept_ancestor`
  WHERE ancestor_concept_id = 35208
  UNION DISTINCT
  SELECT 35208 AS drug_concept_id
)
SELECT DISTINCT de.person_id
FROM `bigquery-public-data.cms_synthetic_patient_data_omop.drug_exposure` de
JOIN quinapril_related_concept_ids qrc
  ON de.drug_concept_id = qrc.drug_concept_id