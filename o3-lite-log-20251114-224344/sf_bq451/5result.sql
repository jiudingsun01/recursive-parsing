WITH filtered_calls AS (   -- 1. keep only chr X SNPs outside the two excluded regions
    SELECT
        c.value:"call_set_name"::string                      AS sample_id ,          -- sample ID
        c.value:"genotype"                                   AS gt                   -- genotype array
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS"  v
         ,LATERAL FLATTEN(input => v."call")            c
    WHERE v."reference_name" = 'X'
      -- exclude the two coordinate ranges
      AND NOT (v."start" BETWEEN 59999          AND 2699519)
      AND NOT (v."start" BETWEEN 154931042      AND 155260559)
      -- keep single-nucleotide variants only
      AND LENGTH(v."reference_bases") = 1
      AND ARRAY_SIZE(v."alternate_bases") = 1
      AND LENGTH( (v."alternate_bases")[0]::string ) = 1
      -- genotype must contain at least one allele
      AND ARRAY_SIZE(c.value:"genotype") >= 1
),
agg AS (                    -- 2. classify genotypes and count per sample
    SELECT
        sample_id,
        COUNT(*)                                                         AS callable_sites,
        SUM( CASE                                                         -- homozygous reference: all alleles = 0
                 WHEN COALESCE(gt[0]::int,0) = 0
                      AND (ARRAY_SIZE(gt)=1 OR COALESCE(gt[1]::int,0)=0)
                 THEN 1 ELSE 0
            END )                                                        AS homo_ref,
        SUM( CASE                                                         -- homozygous alternate: diploid, both same >0
                 WHEN ARRAY_SIZE(gt) >= 2
                      AND gt[0]::int > 0
                      AND gt[1]::int > 0
                      AND gt[0]::int = gt[1]::int
                 THEN 1 ELSE 0
            END )                                                        AS homo_alt
    FROM filtered_calls
    GROUP BY sample_id
)
-- 3. derive heterozygous, SNV counts & percentages, order results
SELECT
    sample_id                                              AS "Sample_ID",
    callable_sites                                         AS "Callable_Sites",
    homo_ref                                               AS "Homozygous_Reference",
    homo_alt                                               AS "Homozygous_Alternate",
    (callable_sites - homo_ref - homo_alt)                 AS "Heterozygous",
    (homo_alt + (callable_sites - homo_ref - homo_alt))    AS "SNV_Count",
    ROUND(
        100.0 * (callable_sites - homo_ref - homo_alt) /
        NULLIF(homo_alt + (callable_sites - homo_ref - homo_alt),0)
    , 4)                                                   AS "Pct_Het_SNV",
    ROUND(
        100.0 * homo_alt /
        NULLIF(homo_alt + (callable_sites - homo_ref - homo_alt),0)
    , 4)                                                   AS "Pct_Hom_Alt_SNV"
FROM agg
ORDER BY "Pct_Het_SNV" DESC, "Sample_ID";