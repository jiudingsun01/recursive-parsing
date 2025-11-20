WITH variant_calls AS (   -- 1. explode every genotype call for SNPs on chr X outside pseudo-autosomal regions
    SELECT
        call.value:"call_set_name"::string           AS SAMPLE_ID ,
        call.value:"genotype"[0]::int                AS ALLELE1   ,
        call.value:"genotype"[1]::int                AS ALLELE2
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v
         ,LATERAL FLATTEN(input => v."call") call
    WHERE v."reference_name" = 'X'
      AND NOT ( v."start" BETWEEN 59999      AND 2699519
             OR v."start" BETWEEN 154931042  AND 155260559 )
      -- keep only biallelic single-base SNPs
      AND LENGTH(v."reference_bases") = 1
      AND ARRAY_SIZE(v."alternate_bases") = 1
      AND LENGTH(v."alternate_bases"[0]::string) = 1
),

classified AS (        -- 2. classify each genotype
    SELECT
        SAMPLE_ID ,
        CASE
            WHEN ALLELE1 = 0 AND ALLELE2 = 0                                THEN 'HOM_REF'
            WHEN ALLELE1 IS NOT NULL AND ALLELE2 IS NOT NULL
                 AND ALLELE1 = ALLELE2 AND ALLELE1 > 0                      THEN 'HOM_ALT'
            WHEN ( ALLELE1 IS NULL OR ALLELE2 IS NULL )
                 AND ( NVL(ALLELE1,0) > 0 OR NVL(ALLELE2,0) > 0 )           THEN 'HET'
            WHEN ALLELE1 IS DISTINCT FROM ALLELE2
                 AND ( NVL(ALLELE1,0) > 0 OR NVL(ALLELE2,0) > 0 )           THEN 'HET'
        END                                                                AS GT_CLASS
    FROM variant_calls
    WHERE NOT ( ALLELE1 IS NULL AND ALLELE2 IS NULL )   -- keep only callable genotypes
),

agg AS (                -- 3. aggregate counts per sample
    SELECT
        SAMPLE_ID,
        COUNT(*)                                                      AS CALLABLE_SITES,
        SUM(CASE WHEN GT_CLASS = 'HOM_REF' THEN 1 ELSE 0 END)         AS HOMO_REF_CNT,
        SUM(CASE WHEN GT_CLASS = 'HOM_ALT' THEN 1 ELSE 0 END)         AS HOMO_ALT_CNT,
        SUM(CASE WHEN GT_CLASS = 'HET'     THEN 1 ELSE 0 END)         AS HET_CNT
    FROM classified
    GROUP BY SAMPLE_ID
),

final AS (              -- 4. derive SNV counts & percentages
    SELECT
        SAMPLE_ID                                       AS "Sample_ID",
        CALLABLE_SITES                                  AS "Callable_Sites",
        HOMO_REF_CNT                                    AS "Homozygous_Reference_Count",
        HOMO_ALT_CNT                                    AS "Homozygous_Alternate_Count",
        HET_CNT                                         AS "Heterozygous_Count",
        (HOMO_ALT_CNT + HET_CNT)                        AS "SNV_Count",
        ROUND( HET_CNT  * 100.0 / NULLIF((HOMO_ALT_CNT + HET_CNT),0), 4)
                                                       AS "Percent_Het_in_SNVs",
        ROUND( HOMO_ALT_CNT * 100.0 / NULLIF((HOMO_ALT_CNT + HET_CNT),0), 4)
                                                       AS "Percent_HomAlt_in_SNVs"
    FROM agg
)

-- 5. return ordered result
SELECT *
FROM final
ORDER BY "Percent_Het_in_SNVs" DESC,
         "Sample_ID";