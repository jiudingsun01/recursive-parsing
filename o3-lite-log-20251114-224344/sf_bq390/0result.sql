/*  Distinct studies in the qin_prostate_repeatability collection that
    (1) contain at least one T2-weighted axial MR series and
    (2) include a segmentation whose SegmentedPropertyType CodeMeaning
        contains the phrase “Peripheral” (captures “Peripheral zone”).  */

WITH t2_axial_mr_studies AS (
    SELECT DISTINCT "StudyInstanceUID"
    FROM IDC.IDC_V17."DICOM_ALL"
    WHERE "collection_id" = 'qin_prostate_repeatability'
      AND "Modality" = 'MR'
      AND "SeriesDescription" IS NOT NULL
      AND "SeriesDescription" ILIKE '%t2%'
      AND ("SeriesDescription" ILIKE '%ax%' OR "SeriesDescription" ILIKE '%axial%')
),
peripheral_zone_studies AS (
    SELECT DISTINCT "StudyInstanceUID"
    FROM IDC.IDC_V17."SEGMENTATIONS"
    WHERE LOWER("SegmentedPropertyType":"CodeMeaning"::string) LIKE '%peripheral%'
)

SELECT DISTINCT t2."StudyInstanceUID"
FROM t2_axial_mr_studies t2
JOIN peripheral_zone_studies pz
  ON t2."StudyInstanceUID" = pz."StudyInstanceUID";