/*  Retrieve, for studies performed in 2001, the PatientID, StudyInstanceUID, StudyDate
    and the CodeMeaning of the FindingSite together with the maximal value observed
    for each requested quantitative measurement.                                              */

WITH study_2001 AS (   -- 1.  DICOM instances whose StudyDate is in 2001
    SELECT
        "PatientID",
        "StudyInstanceUID",
        "StudyDate",
        "SOPInstanceUID"
    FROM IDC.IDC_V17.DICOM_ALL
    WHERE "StudyDate" IS NOT NULL
      AND TO_CHAR("StudyDate", 'YYYY') = '2001'
), 
qmeas AS (             -- 2.  Keep only measurement rows of interest
    SELECT
        "segmentationInstanceUID",
        /* numeric value of the measurement                           */
        CAST("Value" AS FLOAT)                                           AS meas_val,
        /* measurement type (e.g. Elongation, Flatness, …)            */
        "Quantity":"CodeMeaning"::STRING                                 AS quantity_cm,
        /* CodeMeaning of the Finding Site                             */
        "findingSite":"CodeMeaning"::STRING                              AS finding_site_cm
    FROM IDC.IDC_V17.QUANTITATIVE_MEASUREMENTS
    WHERE "Quantity":"CodeMeaning"::STRING IN (
          'Elongation',
          'Flatness',
          'Least Axis in 3D Length',
          'Major Axis in 3D Length',
          'Maximum 3D Diameter of a Mesh',
          'Minor Axis in 3D Length',
          'Sphericity',
          'Surface Area of Mesh',
          'Surface to Volume Ratio',
          'Volume from Voxel Summation',
          'Volume of Mesh'
    )
)
SELECT
    s."PatientID",
    s."StudyInstanceUID",
    s."StudyDate",
    q.finding_site_cm                                            AS "FindingSite_CodeMeaning",

    MAX(CASE WHEN q.quantity_cm = 'Elongation'                     THEN q.meas_val END) AS "Elongation_max",
    MAX(CASE WHEN q.quantity_cm = 'Flatness'                       THEN q.meas_val END) AS "Flatness_max",
    MAX(CASE WHEN q.quantity_cm = 'Least Axis in 3D Length'        THEN q.meas_val END) AS "LeastAxis3DLength_max",
    MAX(CASE WHEN q.quantity_cm = 'Major Axis in 3D Length'        THEN q.meas_val END) AS "MajorAxis3DLength_max",
    MAX(CASE WHEN q.quantity_cm = 'Maximum 3D Diameter of a Mesh'  THEN q.meas_val END) AS "Max3DDiameterMesh_max",
    MAX(CASE WHEN q.quantity_cm = 'Minor Axis in 3D Length'        THEN q.meas_val END) AS "MinorAxis3DLength_max",
    MAX(CASE WHEN q.quantity_cm = 'Sphericity'                     THEN q.meas_val END) AS "Sphericity_max",
    MAX(CASE WHEN q.quantity_cm = 'Surface Area of Mesh'           THEN q.meas_val END) AS "SurfaceAreaMesh_max",
    MAX(CASE WHEN q.quantity_cm = 'Surface to Volume Ratio'        THEN q.meas_val END) AS "SurfaceToVolumeRatio_max",
    MAX(CASE WHEN q.quantity_cm = 'Volume from Voxel Summation'    THEN q.meas_val END) AS "VolumeFromVoxelSummation_max",
    MAX(CASE WHEN q.quantity_cm = 'Volume of Mesh'                 THEN q.meas_val END) AS "VolumeOfMesh_max"

FROM study_2001           AS s
JOIN qmeas                AS q
  ON q."segmentationInstanceUID" = s."SOPInstanceUID"

GROUP BY
    s."PatientID",
    s."StudyInstanceUID",
    s."StudyDate",
    q.finding_site_cm

ORDER BY
    s."PatientID",
    s."StudyInstanceUID",
    s."StudyDate";