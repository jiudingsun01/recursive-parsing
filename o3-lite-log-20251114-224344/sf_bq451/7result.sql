WITH per_call AS (
    SELECT
        c.value:"call_set_name"::STRING       AS "Sample_ID",
        c.value:"genotype"                    AS "gt",
        c.value:"genotype"[0]::INT            AS allele0,
        c.value:"genotype"[1]::INT            AS allele1
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS"  v,
         LATERAL FLATTEN(input => v."call") c
    WHERE v."reference_name" = 'X'
      AND v."VT" = 'SNP'                      -- keep SNPs only
      AND NOT (v."start" BETWEEN 59999 AND 2699519 
               OR  v."start" BETWEEN 154931042 AND 155260559)   -- exclude specified regions
      AND ARRAY_SIZE(c.value:"genotype") >= 1                    -- require at least one allele
)

SELECT
    "Sample_ID",

    /* total callable genotype sites (any call with ≥1 allele) */
    COUNT(*)                                              AS "Callable_Sites",

    /* homozygous reference: two alleles present and both 0 */
    SUM(CASE WHEN allele0 = 0 AND NVL(allele1,0) = 0 THEN 1 ELSE 0 END)  AS "Hom_Ref",

    /* homozygous alternate: two identical non-zero alleles */
    SUM(
        CASE WHEN allele0 IS NOT NULL 
                  AND allele0 > 0 
                  AND allele0 = NVL(allele1, allele0)
             THEN 1 ELSE 0 END)                         AS "Hom_Alt",

    /* heterozygous: alleles differ OR second allele missing, with ≥1 non-zero allele */
    SUM(
        CASE 
            WHEN ( (allele1 IS NULL) OR (allele0 <> NVL(allele1, allele0)) )
                 AND (allele0 > 0 OR NVL(allele1,0) > 0)
            THEN 1 ELSE 0 END)                          AS "Hets",

    /* total SNVs = Hom_Alt + Hets */
    SUM(
        CASE 
            WHEN (allele0 IS NOT NULL) 
                 AND (allele0 > 0 OR NVL(allele1,0) > 0)
            THEN 1 ELSE 0 END)                          AS "SNV_Total",

    /* % heterozygous among SNVs */
    ROUND(
        100.0 * SUM(
            CASE 
                WHEN ( (allele1 IS NULL) OR (allele0 <> NVL(allele1, allele0)) )
                     AND (allele0 > 0 OR NVL(allele1,0) > 0)
                THEN 1 ELSE 0 END
        ) / NULLIF(
            SUM(
                CASE 
                    WHEN (allele0 IS NOT NULL) 
                         AND (allele0 > 0 OR NVL(allele1,0) > 0)
                    THEN 1 ELSE 0 END
            ), 0), 4)                                   AS "Pct_Hets_in_SNVs",

    /* % homozygous alternate among SNVs */
    ROUND(
        100.0 * SUM(
            CASE 
                WHEN allele0 IS NOT NULL 
                     AND allele0 > 0 
                     AND allele0 = NVL(allele1, allele0)
                THEN 1 ELSE 0 END
        ) / NULLIF(
            SUM(
                CASE 
                    WHEN (allele0 IS NOT NULL) 
                         AND (allele0 > 0 OR NVL(allele1,0) > 0)
                    THEN 1 ELSE 0 END
            ), 0), 4)                                   AS "Pct_HomAlt_in_SNVs"

FROM per_call
GROUP BY "Sample_ID"
ORDER BY "Pct_Hets_in_SNVs" DESC, "Sample_ID";