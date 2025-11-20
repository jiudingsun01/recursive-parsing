/* ---------------------------------------------------------------------------
   Common autosomal variants (allele frequency ≥ 0.05) shared by N samples
   within each super-population of the 1000 Genomes data set
---------------------------------------------------------------------------*/
WITH pop_size AS (            -- population size per super-population
    SELECT 
        "Super_Population"                    AS sp ,
        COUNT(DISTINCT "Sample")              AS population_size
    FROM "_1000_GENOMES"._1000_GENOMES."SAMPLE_INFO"
    WHERE "Super_Population" IS NOT NULL
    GROUP BY "Super_Population"
),

variant_expanded AS (         -- explode calls, keep only autosomes
    SELECT
        v."reference_name"::STRING            AS chr ,
        v."start"                             AS pos ,
        v."alternate_bases"::STRING           AS alt ,
        v."AFR_AF"                            AS afr_af ,
        v."EUR_AF"                            AS eur_af ,
        v."AMR_AF"                            AS amr_af ,
        v."ASN_AF"                            AS asn_af ,
        c.value:"call_set_name"::STRING       AS sample_id ,
        NVL(c.value:"genotype"[0]::INT ,0)
        + NVL(c.value:"genotype"[1]::INT ,0)  AS gt_sum
    FROM "_1000_GENOMES"._1000_GENOMES."VARIANTS"  v ,
         LATERAL FLATTEN (INPUT => v."call")       c
    WHERE v."reference_name" NOT IN ('X','Y','MT')     -- autosomes only
),

sample_super AS (              -- add super-population; keep non-ref genotypes
    SELECT 
        ve.* ,
        s."Super_Population"                  AS sp
    FROM variant_expanded ve
    JOIN "_1000_GENOMES"._1000_GENOMES."SAMPLE_INFO" s
      ON ve.sample_id = s."Sample"
    WHERE s."Super_Population" IS NOT NULL
      AND ve.gt_sum > 0                       -- carrier of ≥1 alt allele
),

variant_sample_counts_raw AS ( -- count carriers of each variant per super-pop
    SELECT
        sp ,
        chr ,
        pos ,
        alt ,
        afr_af , eur_af , amr_af , asn_af ,
        COUNT(DISTINCT sample_id)             AS samples_with_variant
    FROM sample_super
    GROUP BY sp, chr, pos, alt, afr_af, eur_af, amr_af, asn_af
),

variant_sample_counts AS (     -- keep only common variants (AF ≥ 0.05 per pop)
    SELECT 
        vscr.* ,
        CASE 
            WHEN sp = 'AFR' AND NVL(afr_af,0) >= 0.05 THEN TRUE
            WHEN sp = 'EUR' AND NVL(eur_af,0) >= 0.05 THEN TRUE
            WHEN sp = 'AMR' AND NVL(amr_af,0) >= 0.05 THEN TRUE
            WHEN sp = 'ASN' AND NVL(asn_af,0) >= 0.05 THEN TRUE
            ELSE FALSE
        END                                    AS is_common_variant
    FROM variant_sample_counts_raw vscr
    WHERE   (sp = 'AFR' AND NVL(afr_af,0) >= 0.05)
         OR (sp = 'EUR' AND NVL(eur_af,0) >= 0.05)
         OR (sp = 'AMR' AND NVL(amr_af,0) >= 0.05)
         OR (sp = 'ASN' AND NVL(asn_af,0) >= 0.05)
),

final_counts AS (              -- number of variants shared by N samples
    SELECT 
        vsc.sp                                 AS super_population ,
        ps.population_size                     AS population_size ,
        vsc.is_common_variant ,
        vsc.samples_with_variant               AS samples_with_variant ,
        COUNT(*)                               AS variants_count
    FROM variant_sample_counts vsc
    JOIN pop_size ps
      ON vsc.sp = ps.sp
    GROUP BY vsc.sp, ps.population_size, vsc.is_common_variant, vsc.samples_with_variant
)

SELECT
    super_population ,
    population_size ,
    is_common_variant ,
    samples_with_variant ,
    variants_count
FROM final_counts
ORDER BY super_population, samples_with_variant;