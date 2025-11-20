SELECT 
    "Filename",
    "HTAN_Parent_Biospecimen_ID",
    "Component",
    "File_Format",
    "entityId"     AS "Entity_ID",
    "Run_ID"
FROM (
    /* Spatial-Tx / scRNA-seq 10x Visium Level 1 */
    SELECT 
        "Filename",
        "HTAN_Parent_Biospecimen_ID",
        "Component",
        "File_Format",
        "entityId",
        "Run_ID"
    FROM HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL1_METADATA_CURRENT"

    UNION ALL

    /* Spatial-Tx / scRNA-seq 10x Visium Level 2 */
    SELECT 
        "Filename",
        "HTAN_Parent_Biospecimen_ID",
        "Component",
        "File_Format",
        "entityId",
        "Run_ID"
    FROM HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL2_METADATA_CURRENT"

    UNION ALL

    /* Spatial-Tx / scRNA-seq 10x Visium Level 3 */
    SELECT 
        "Filename",
        "HTAN_Parent_Biospecimen_ID",
        "Component",
        "File_Format",
        "entityId",
        "Run_ID"
    FROM HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL3_METADATA_CURRENT"

    UNION ALL

    /* Spatial-Tx / scRNA-seq 10x Visium Level 4 */
    SELECT 
        "Filename",
        "HTAN_Parent_Biospecimen_ID",
        "Component",
        "File_Format",
        "entityId",
        "Run_ID"
    FROM HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL4_METADATA_CURRENT"

    UNION ALL

    /* Spatial-Tx Auxiliary Files */
    SELECT 
        "Filename",
        "HTAN_Parent_Biospecimen_ID",
        "Component",
        "File_Format",
        "entityId",
        "Run_ID"
    FROM HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_AUXILIARYFILES_METADATA_CURRENT"
) AS combined
WHERE "Run_ID" = 'HT264P1-S1H2Fc2U1Z1Bs1-H2Bs2-Test';