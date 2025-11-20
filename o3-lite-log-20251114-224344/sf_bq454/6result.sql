WITH population_size AS (
    -- total number of samples for every super-population
    SELECT
        "Super_Population"                     AS super_pop,
        COUNT(DISTINCT "Sample")               AS pop_size
    FROM "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO"
    GROUP BY "Super_Population"
),
call_expanded AS (
    -- expand every variant’s CALL array and keep only autosomal chromosomes
    SELECT
        v."reference_name"                                     AS chr,
        v."start"                                              AS pos,
        v."alternate_bases"::string                            AS alt,
        c.value:"call_set_name"::string                        AS sample_id,
        /* 1 if the sample carries ≥1 alternate allele, else 0 */
        CASE
            WHEN COALESCE(c.value:"genotype"[0]::INT,0) > 0
              OR COALESCE(c.value:"genotype"[1]::INT,0) > 0
            THEN 1 ELSE 0
        END                                                    AS has_alt,
        s."Super_Population"                                   AS super_pop,
        COALESCE(v."AFR_AF",0)                                 AS afr_af,
        COALESCE(v."EUR_AF",0)                                 AS eur_af,
        COALESCE(v."ASN_AF",0)                                 AS asn_af,
        COALESCE(v."AMR_AF",0)                                 AS amr_af
    FROM "_1000_GENOMES"."_1000_GENOMES"."VARIANTS" v
         ,LATERAL FLATTEN(input => v."call") c
         JOIN "_1000_GENOMES"."_1000_GENOMES"."SAMPLE_INFO" s
           ON s."Sample" = c.value:"call_set_name"::string
    WHERE v."reference_name" IN ('1','2','3','4','5','6','7','8','9','10',
                                 '11','12','13','14','15','16','17','18',
                                 '19','20','21','22')          -- autosomes only
),
call_with_pop_af AS (
    -- attach the correct super-population allele frequency to every call
    SELECT
        chr,
        pos,
        alt,
        super_pop,
        has_alt,
        CASE super_pop
            WHEN 'AFR' THEN afr_af
            WHEN 'EUR' THEN eur_af
            WHEN 'AMR' THEN amr_af
            WHEN 'EAS' THEN asn_af         -- 1000G East Asian freq is in ASN_AF
            WHEN 'ASN' THEN asn_af         -- safeguard if labelled ASN
            ELSE NULL
        END                                AS pop_af
    FROM call_expanded
),
variant_level AS (
    -- one row per (variant, super-population) with counts & allele frequency
    SELECT
        chr,
        pos,
        alt,
        super_pop,
        MAX(pop_af)                               AS pop_af,
        SUM(has_alt)                              AS samples_with_variant
    FROM call_with_pop_af
    GROUP BY chr, pos, alt, super_pop
    HAVING MAX(pop_af) >= 0.05                    -- keep only common variants
),
summary AS (
    -- final aggregation: how many variants are shared by exactly N samples
    SELECT
        v.super_pop,
        ps.pop_size,
        TRUE                                      AS is_common_variant,
        v.samples_with_variant,
        COUNT(*)                                  AS variant_count
    FROM variant_level v
    JOIN population_size ps
      ON v.super_pop = ps.super_pop
    GROUP BY v.super_pop, ps.pop_size, is_common_variant, v.samples_with_variant
)
SELECT *
FROM summary
ORDER BY super_pop, samples_with_variant;