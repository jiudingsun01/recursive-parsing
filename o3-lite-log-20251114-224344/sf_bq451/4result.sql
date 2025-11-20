/*  SNP genotypes on chr X outside PAR; counts & percentages per sample  */
WITH filtered_calls AS (
    /* keep only SNPs on chr X outside the two PAR intervals
       and explode the per-sample calls */
    SELECT
        c.value:"call_set_name"::string AS sample_id,
        c.value:"genotype"[0]::int      AS allele1,
        c.value:"genotype"[1]::int      AS allele2
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v,
         LATERAL FLATTEN(input => v."call") c
    WHERE v."reference_name" = 'X'
          AND v."VT" = 'SNP'                         -- keep only SNPs
          AND NOT (v."start" BETWEEN 59999      AND 2699519
                   OR v."start" BETWEEN 154931042 AND 155260559) -- exclude PAR
          AND ARRAY_SIZE(c.value:"genotype") >= 1                -- at least one allele
),
tally AS (
    SELECT
        sample_id,
        COUNT(*)                                                             AS callable_sites,
        SUM(CASE WHEN allele1 = 0 AND allele2 = 0                          THEN 1 ELSE 0 END) AS hom_ref,
        SUM(CASE WHEN allele1 IS NOT NULL AND allele2 IS NOT NULL
                     AND allele1 = allele2 AND allele1 > 0                 THEN 1 ELSE 0 END) AS hom_alt,
        SUM(CASE WHEN ( (allele1 IS NULL AND allele2 IS NOT NULL AND allele2 > 0)
                        OR (allele2 IS NULL AND allele1 IS NOT NULL AND allele1 > 0)
                        OR (allele1 IS NOT NULL AND allele2 IS NOT NULL AND allele1 <> allele2) )
                 THEN 1 ELSE 0 END)                                        AS het
    FROM filtered_calls
    GROUP BY sample_id
)
SELECT
    sample_id                                                 AS "Sample",
    callable_sites,
    hom_ref                                                   AS homozygous_reference,
    hom_alt                                                   AS homozygous_alternate,
    het                                                       AS heterozygous,
    hom_alt + het                                             AS snv_total,
    ROUND(het       * 100.0 / NULLIF(hom_alt + het, 0), 4)    AS heterozygous_snvs_pct,
    ROUND(hom_alt   * 100.0 / NULLIF(hom_alt + het, 0), 4)    AS homozygous_alt_snvs_pct
FROM tally
ORDER BY heterozygous_snvs_pct DESC,
         "Sample";