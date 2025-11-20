WITH filtered_variants AS (   -- 1. keep only Chr X SNPs outside the two excluded regions
    SELECT 
        v."call"
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v
    WHERE v."reference_name" = 'X'
      AND v."VT" = 'SNP'
      AND NOT ( (v."start" BETWEEN 59999      AND 2699519)
             OR (v."start" BETWEEN 154931042 AND 155260559) )
),                                                           
calls AS (                -- 2. explode the calls array to one row per sample/variant
    SELECT
        c.value:"call_set_name"::STRING          AS sample_id,
        c.value:"genotype"                       AS g
    FROM filtered_variants,
         LATERAL FLATTEN(input => filtered_variants."call") c
    WHERE c.value:"genotype" IS NOT NULL        -- at least one allele present
),                                                           
classified AS (           -- 3. classify each genotype
    SELECT
        sample_id,
        CASE
            WHEN COALESCE(g[0]::INT,0)=0 
             AND COALESCE(g[1]::INT,0)=0                          THEN 'hom_ref'
            WHEN g[0] IS NOT NULL 
             AND g[1] IS NOT NULL 
             AND g[0]::INT = g[1]::INT 
             AND g[0]::INT > 0                                    THEN 'hom_alt'
            WHEN (g[1] IS NULL OR g[0]::INT <> g[1]::INT)
             AND (COALESCE(g[0]::INT,0)>0 OR COALESCE(g[1]::INT,0)>0)
                                                                  THEN 'het'
            ELSE NULL
        END                                                       AS genotype_class
    FROM calls
),                                                           
aggregated AS (           -- 4. aggregate counts per sample
    SELECT
        sample_id,
        COUNT(*)                                             AS callable_sites,
        SUM(CASE WHEN genotype_class='hom_ref' THEN 1 ELSE 0 END) AS hom_ref_cnt,
        SUM(CASE WHEN genotype_class='hom_alt' THEN 1 ELSE 0 END) AS hom_alt_cnt,
        SUM(CASE WHEN genotype_class='het'     THEN 1 ELSE 0 END) AS het_cnt
    FROM classified
    WHERE genotype_class IS NOT NULL
    GROUP BY sample_id
)                                                            
SELECT
    sample_id                                       AS "Sample_ID",
    callable_sites                                  AS "Callable_Sites",
    hom_ref_cnt                                     AS "Homozygous_Reference",
    hom_alt_cnt                                     AS "Homozygous_Alternate",
    het_cnt                                         AS "Heterozygous",
    hom_alt_cnt + het_cnt                           AS "SNV_Count",
    ROUND(het_cnt * 100.0 / NULLIF(hom_alt_cnt + het_cnt,0), 4)  AS "Percent_Het_in_SNV",
    ROUND(hom_alt_cnt * 100.0 / NULLIF(hom_alt_cnt + het_cnt,0), 4) AS "Percent_HomAlt_in_SNV"
FROM aggregated
ORDER BY "Percent_Het_in_SNV" DESC, "Sample_ID";