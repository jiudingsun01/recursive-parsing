WITH qm AS (
    SELECT
        "segmentationInstanceUID",
        "Quantity":"CodeMeaning"::string      AS "qty_codemeaning",
        TO_NUMBER("Value")                    AS "val",
        "findingSite":"CodeMeaning"::string   AS "finding_site_cm"
    FROM IDC.IDC_V17."QUANTITATIVE_MEASUREMENTS"
    WHERE "Quantity":"CodeMeaning"::string IN (
          'Elongation',
          'Flatness',
          'Least Axis in 3D Length',
          'Major Axis in 3D Length',
          'Maximum 3D Diameter of a Mesh',
          'Minor Axis in 3D Length',
          'Sphericity',
          'Surface Area of Mesh',
          'Surface area of mesh',          -- included variant spelling
          'Surface to Volume Ratio',
          'Volume from Voxel Summation',
          'Volume of Mesh'
    )
)

SELECT
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate",
    qm."finding_site_cm"                                             AS "FindingSite_CodeMeaning",
    MAX(CASE WHEN qm."qty_codemeaning" = 'Elongation'                    THEN qm."val" END) AS "Max_Elongation",
    MAX(CASE WHEN qm."qty_codemeaning" = 'Flatness'                      THEN qm."val" END) AS "Max_Flatness",
    MAX(CASE WHEN qm."qty_codemeaning" = 'Least Axis in 3D Length'       THEN qm."val" END) AS "Max_Least_Axis_3D_Length",
    MAX(CASE WHEN qm."qty_codemeaning" = 'Major Axis in 3D Length'       THEN qm."val" END) AS "Max_Major_Axis_3D_Length",
    MAX(CASE WHEN qm."qty_codemeaning" = 'Maximum 3D Diameter of a Mesh' THEN qm."val" END) AS "Max_Max_3D_Diameter_Mesh",
    MAX(CASE WHEN qm."qty_codemeaning" = 'Minor Axis in 3D Length'       THEN qm."val" END) AS "Max_Minor_Axis_3D_Length",
    MAX(CASE WHEN qm."qty_codemeaning" = 'Sphericity'                    THEN qm."val" END) AS "Max_Sphericity",
    MAX(CASE WHEN qm."qty_codemeaning" IN ('Surface Area of Mesh','Surface area of mesh')
                                                                     THEN qm."val" END)     AS "Max_Surface_Area_Mesh",
    MAX(CASE WHEN qm."qty_codemeaning" = 'Surface to Volume Ratio'       THEN qm."val" END) AS "Max_Surface_to_Volume_Ratio",
    MAX(CASE WHEN qm."qty_codemeaning" = 'Volume from Voxel Summation'   THEN qm."val" END) AS "Max_Volume_from_Voxel_Summation",
    MAX(CASE WHEN qm."qty_codemeaning" = 'Volume of Mesh'                THEN qm."val" END) AS "Max_Volume_of_Mesh"
FROM
    IDC.IDC_V17."DICOM_ALL" d
JOIN
    qm
    ON qm."segmentationInstanceUID" = d."SOPInstanceUID"
WHERE
    d."StudyDate" IS NOT NULL
    AND YEAR(d."StudyDate") = 2001
GROUP BY
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate",
    qm."finding_site_cm"
ORDER BY
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate";