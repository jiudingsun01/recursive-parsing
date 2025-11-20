WITH samples AS (   -- list of samples and their super–population
    SELECT 
        "Sample"          AS sample_name ,
        "Super_Population"
    FROM _1000_GENOMES._1000_GENOMES."SAMPLE_INFO"
    WHERE "Super_Population" IS NOT NULL
), 

pop_sizes AS (      -- size of every super–population
    SELECT 
        "Super_Population",
        COUNT(*) AS pop_size
    FROM samples
    GROUP BY "Super_Population"
), 

-- explode every genotype call, keep only autosomes
variant_calls AS (
    SELECT
        v."reference_name" ,
        v."start"          ,
        v."reference_bases",
        v."alternate_bases",
        c.value:"call_set_name"::STRING                         AS sample_name,
        c.value:"genotype"[0]::INT                              AS allele1 ,
        c.value:"genotype"[1]::INT                              AS allele2
    FROM _1000_GENOMES._1000_GENOMES."VARIANTS"  v ,
         LATERAL FLATTEN (INPUT => v."call")      c
    WHERE v."reference_name" NOT IN ('X','Y','MT')              -- autosomes only
), 

-- add super–population label and mark whether sample has ≥1 alt allele
variant_sample_pop AS (
    SELECT
        vc."reference_name",
        vc."start",
        vc."reference_bases",
        vc."alternate_bases",
        s."Super_Population",
        vc.sample_name,
        IFF(vc.allele1 + vc.allele2 > 0 , 1 , 0)               AS has_alt ,
        (vc.allele1 + vc.allele2)                              AS alt_allele_cnt
    FROM variant_calls vc
    JOIN samples      s
      ON vc.sample_name = s.sample_name
), 

-- per-variant / super-population metrics
variant_pop_metrics AS (
    SELECT
        "reference_name",
        "start",
        "reference_bases",
        "alternate_bases",
        "Super_Population",
        SUM(alt_allele_cnt)                                   AS total_alt_alleles,
        COUNT_IF(has_alt = 1)                                 AS samples_with_alt
    FROM variant_sample_pop
    GROUP BY
        "reference_name",
        "start",
        "reference_bases",
        "alternate_bases",
        "Super_Population"
), 

-- keep only common variants (allele frequency ≥0.05 in that population)
common_variants AS (
    SELECT
        vpm.*,
        ps.pop_size,
        (total_alt_alleles::FLOAT) / (ps.pop_size * 2)        AS allele_frequency
    FROM variant_pop_metrics vpm
    JOIN pop_sizes         ps
      ON vpm."Super_Population" = ps."Super_Population"
    WHERE (total_alt_alleles::FLOAT) / (ps.pop_size * 2) >= 0.05
)

-- final aggregation: for each super-population report how many variants
-- are shared by exactly N samples within that population
SELECT
    "Super_Population"                                         AS super_population,
    pop_size                                                   AS population_size,
    TRUE                                                       AS is_common_variant,   -- satisfies AF ≥0.05
    samples_with_alt                                           AS samples_sharing_variant,
    COUNT(*)                                                   AS variants_count
FROM common_variants
GROUP BY
    "Super_Population",
    pop_size,
    samples_with_alt
ORDER BY
    "Super_Population",
    samples_with_alt;