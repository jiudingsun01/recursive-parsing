SELECT
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate",
    q."findingSite":"CodeMeaning"::string                    AS "FindingSite_CodeMeaning",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Elongation'                       THEN q."Value" END) AS "Elongation_max",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Flatness'                         THEN q."Value" END) AS "Flatness_max",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Least Axis in 3D Length'          THEN q."Value" END) AS "LeastAxis3DLength_max",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Major Axis in 3D Length'          THEN q."Value" END) AS "MajorAxis3DLength_max",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Maximum 3D Diameter of a Mesh'    THEN q."Value" END) AS "Max3DDiameterOfMesh_max",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Minor Axis in 3D Length'          THEN q."Value" END) AS "MinorAxis3DLength_max",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Sphericity'                       THEN q."Value" END) AS "Sphericity_max",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Surface area of mesh'             THEN q."Value" END) AS "SurfaceAreaOfMesh_max",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Surface to Volume Ratio'          THEN q."Value" END) AS "SurfaceToVolumeRatio_max",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Volume from Voxel Summation'      THEN q."Value" END) AS "VolumeFromVoxelSummation_max",
    MAX(CASE WHEN q."Quantity":"CodeMeaning"::string = 'Volume of mesh'                   THEN q."Value" END) AS "VolumeOfMesh_max"
FROM
    IDC.IDC_V17.DICOM_ALL                AS d
JOIN
    IDC.IDC_V17.QUANTITATIVE_MEASUREMENTS AS q
        ON q."segmentationInstanceUID" = d."SOPInstanceUID"
WHERE
    d."StudyDate" BETWEEN '2001-01-01' AND '2001-12-31'
GROUP BY
    d."PatientID",
    d."StudyInstanceUID",
    d."StudyDate",
    q."findingSite":"CodeMeaning"::string
ORDER BY
    d."PatientID",
    d."StudyInstanceUID";