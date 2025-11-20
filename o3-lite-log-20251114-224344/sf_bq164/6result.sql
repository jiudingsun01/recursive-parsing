SELECT 
    "Filename",
    "HTAN_Parent_Biospecimen_ID",
    "Component",
    "File_Format",
    "entityId"          AS "Entity_ID",
    "Run_ID"
FROM
(
    /* Level-1 */
    SELECT 
        "Filename",
        "HTAN_Parent_Biospecimen_ID",
        "Component",
        "File_Format",
        "entityId",
        "Run_ID"
    FROM HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL1_METADATA_CURRENT"
    WHERE "Run_ID" = 'HT264P1-S1H2Fc2U1Z1Bs1-H2Bs2-Test'
    
    UNION ALL
    
    /* Level-2 */
    SELECT 
        "Filename",
        "HTAN_Parent_Biospecimen_ID",
        "Component",
        "File_Format",
        "entityId",
        "Run_ID"
    FROM HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL2_METADATA_CURRENT"
    WHERE "Run_ID" = 'HT264P1-S1H2Fc2U1Z1Bs1-H2Bs2-Test'
    
    UNION ALL
    
    /* Level-3 */
    SELECT 
        "Filename",
        "HTAN_Parent_Biospecimen_ID",
        "Component",
        "File_Format",
        "entityId",
        "Run_ID"
    FROM HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL3_METADATA_CURRENT"
    WHERE "Run_ID" = 'HT264P1-S1H2Fc2U1Z1Bs1-H2Bs2-Test'
    
    UNION ALL
    
    /* Level-4 */
    SELECT 
        "Filename",
        "HTAN_Parent_Biospecimen_ID",
        "Component",
        "File_Format",
        "entityId",
        "Run_ID"
    FROM HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_SCRNASEQ_LEVEL4_METADATA_CURRENT"
    WHERE "Run_ID" = 'HT264P1-S1H2Fc2U1Z1Bs1-H2Bs2-Test'
    
    UNION ALL
    
    /* Auxiliary files */
    SELECT 
        "Filename",
        "HTAN_Parent_Biospecimen_ID",
        "Component",
        "File_Format",
        "entityId",
        "Run_ID"
    FROM HTAN_2.HTAN."_10XVISIUM_SPATIALTRANSCRIPTOMICS_AUXILIARYFILES_METADATA_CURRENT"
    WHERE "Run_ID" = 'HT264P1-S1H2Fc2U1Z1Bs1-H2Bs2-Test'
) AS consolidated
ORDER BY 
    "Component",
    "Filename";