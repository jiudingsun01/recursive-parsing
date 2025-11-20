WITH region_variants AS (           -- 1. variants within the requested region
    SELECT  "reference_name",
            "start",
            "end",
            "reference_bases",
            ARRAY_DISTINCT("alternate_bases")                       AS alt_bases,   -- distinct alternate alleles
            "VT",                                                   -- variant type
            "AF",                                                   -- global AF (1KG)
            "AFR_AF",
            "EUR_AF",
            "ASN_AF",
            "AMR_AF",
            "call"
    FROM    "_1000_GENOMES"."_1000_GENOMES"."VARIANTS"
    WHERE   "reference_name" = '17'
      AND   "start" BETWEEN 41196311 AND 41277499
),
flat_calls AS (                -- 2. explode call array (one row per sample genotype)
    SELECT  rv."reference_name",
            rv."start",
            rv."end",
            rv."reference_bases",
            rv.alt_bases,
            rv."VT"                  AS variant_type,
            rv."AF"                  AS AF_GLOBAL,
            rv."AFR_AF",
            rv."EUR_AF",
            rv."ASN_AF",
            rv."AMR_AF",
            fc.value:"genotype"      AS genotype                -- array of two alleles
    FROM    region_variants rv,
            LATERAL FLATTEN ( input => rv."call" ) fc
    WHERE   fc.value:"genotype" IS NOT NULL
),
genotype_counts AS (            -- 3. observed genotype counts
    SELECT  "reference_name",
            "start",
            "end",
            "reference_bases",
            alt_bases,
            variant_type,
            AF_GLOBAL,
            "AFR_AF",
            "EUR_AF",
            "ASN_AF",
            "AMR_AF",
            COUNT(*)                                                                  AS total_genotypes,
            SUM( CASE WHEN genotype[0]::INT = 0 AND genotype[1]::INT = 0 THEN 1 ELSE 0 END )        AS obs_hom_ref,
            SUM( CASE WHEN (genotype[0]::INT = 0 AND genotype[1]::INT = 1) 
                           OR (genotype[0]::INT = 1 AND genotype[1]::INT = 0) THEN 1 ELSE 0 END )   AS obs_het,
            SUM( CASE WHEN genotype[0]::INT = 1 AND genotype[1]::INT = 1 THEN 1 ELSE 0 END )        AS obs_hom_alt
    FROM    flat_calls
    GROUP BY "reference_name","start","end","reference_bases",alt_bases,
             variant_type,AF_GLOBAL,"AFR_AF","EUR_AF","ASN_AF","AMR_AF"
),
allele_freqs AS (               -- 4. allele frequencies
    SELECT  *,
            (2*obs_hom_ref + obs_het)::FLOAT / (2*total_genotypes)   AS ref_freq,
            (2*obs_hom_alt + obs_het)::FLOAT / (2*total_genotypes)   AS alt_freq
    FROM    genotype_counts
),
hwe AS (                         -- 5. expected counts & chi-square
    SELECT  "reference_name",
            "start",
            "end",
            "reference_bases",
            alt_bases                      AS "distinct_alternate_bases",
            variant_type,
            total_genotypes,
            obs_hom_ref,
            obs_het,
            obs_hom_alt,
            ROUND( total_genotypes * ref_freq * ref_freq                    , 4)  AS exp_hom_ref,
            ROUND( total_genotypes * 2 * ref_freq * alt_freq                , 4)  AS exp_het,
            ROUND( total_genotypes * alt_freq * alt_freq                    , 4)  AS exp_hom_alt,
            ROUND(
                  COALESCE( POWER(obs_hom_ref - (total_genotypes*ref_freq*ref_freq),2)
                             / NULLIF( total_genotypes*ref_freq*ref_freq , 0 ), 0 )
                + COALESCE( POWER(obs_het - (total_genotypes*2*ref_freq*alt_freq),2)
                             / NULLIF( total_genotypes*2*ref_freq*alt_freq , 0 ), 0 )
                + COALESCE( POWER(obs_hom_alt - (total_genotypes*alt_freq*alt_freq),2)
                             / NULLIF( total_genotypes*alt_freq*alt_freq , 0 ), 0 )
                , 4)                                                                AS chi_squared_score,
            ROUND(ref_freq , 4)                                                     AS ref_allele_frequency,
            ROUND(alt_freq , 4)                                                     AS alt_allele_frequency,
            ROUND(AF_GLOBAL , 4)                                                    AS onekg_af,
            ROUND("AFR_AF"  , 4)                                                    AS afr_af,
            ROUND("EUR_AF"  , 4)                                                    AS eur_af,
            ROUND("ASN_AF"  , 4)                                                    AS asn_af,
            ROUND("AMR_AF"  , 4)                                                    AS amr_af
    FROM    allele_freqs
)
SELECT *
FROM   hwe
ORDER BY "start";