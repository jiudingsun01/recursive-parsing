WITH qm AS (
    /*  Keep only the quantitative-measurement rows whose Quantity.CodeMeaning
        corresponds to one of the requested metrics; also extract the CodeMeaning
        of the Finding Site for later grouping                                            */
    SELECT
        "segmentationInstanceUID",
        "Quantity":"CodeMeaning"::string          AS quantity_name,
        "Value"                                   AS measurement_value,
        "findingSite":"CodeMeaning"::string       AS finding_site
    FROM  "IDC"."IDC_V17"."QUANTITATIVE_MEASUREMENTS"
    WHERE "Quantity":"CodeMeaning"::string IN (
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
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate",
    qm.finding_site                                           AS "FindingSiteCodeMeaning",

    /* maximum of each requested measurement */
    MAX(CASE WHEN qm.quantity_name = 'Elongation'                    THEN qm.measurement_value END) AS "Max_Elongation",
    MAX(CASE WHEN qm.quantity_name = 'Flatness'                      THEN qm.measurement_value END) AS "Max_Flatness",
    MAX(CASE WHEN qm.quantity_name = 'Least Axis in 3D Length'       THEN qm.measurement_value END) AS "Max_Least_Axis_3D_Length",
    MAX(CASE WHEN qm.quantity_name = 'Major Axis in 3D Length'       THEN qm.measurement_value END) AS "Max_Major_Axis_3D_Length",
    MAX(CASE WHEN qm.quantity_name = 'Maximum 3D Diameter of a Mesh' THEN qm.measurement_value END) AS "Max_Max_3D_Diameter_Mesh",
    MAX(CASE WHEN qm.quantity_name = 'Minor Axis in 3D Length'       THEN qm.measurement_value END) AS "Max_Minor_Axis_3D_Length",
    MAX(CASE WHEN qm.quantity_name = 'Sphericity'                    THEN qm.measurement_value END) AS "Max_Sphericity",
    MAX(CASE WHEN qm.quantity_name = 'Surface Area of Mesh'          THEN qm.measurement_value END) AS "Max_Surface_Area_Mesh",
    MAX(CASE WHEN qm.quantity_name = 'Surface to Volume Ratio'       THEN qm.measurement_value END) AS "Max_Surface_to_Volume_Ratio",
    MAX(CASE WHEN qm.quantity_name = 'Volume from Voxel Summation'   THEN qm.measurement_value END) AS "Max_Volume_from_Voxel_Sum",
    MAX(CASE WHEN qm.quantity_name = 'Volume of Mesh'                THEN qm.measurement_value END) AS "Max_Volume_of_Mesh"

FROM   "IDC"."IDC_V17"."DICOM_ALL" d
JOIN   qm
       ON qm."segmentationInstanceUID" = d."SOPInstanceUID"
WHERE  EXTRACT(year FROM d."StudyDate") = 2001          -- keep only studies from year 2001
GROUP BY
       d."PatientID",
       d."StudyInstanceUID",
       d."StudyDate",
       qm.finding_site
ORDER BY
       d."PatientID",
       d."StudyInstanceUID",
       d."StudyDate",
       qm.finding_site;