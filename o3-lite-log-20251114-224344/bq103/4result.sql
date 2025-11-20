-- Summary statistics for gnomAD v3 genomes variants on chr1
-- Region: 55,039,447 – 55,064,852 (length = 25,406 bp)

WITH region_variants AS (
  SELECT
    start_position,
    AN,
    alternate_bases
  FROM `bigquery-public-data.gnomAD.v3_genomes__chr1`
  WHERE start_position BETWEEN 55039447 AND 55064852
),

basic_stats AS (
  SELECT
    COUNT(*) AS variant_count,
    SUM(AN)  AS total_AN
  FROM region_variants
),

allele_stats AS (
  SELECT
    SUM(alt.AC) AS total_AC
  FROM region_variants
  CROSS JOIN UNNEST(alternate_bases) AS alt
),

gene_symbols_agg AS (
  SELECT
    STRING_AGG(DISTINCT vep_rec.SYMBOL, ', ' ORDER BY vep_rec.SYMBOL) AS distinct_gene_symbols
  FROM region_variants
  CROSS JOIN UNNEST(alternate_bases) AS alt
  CROSS JOIN UNNEST(alt.vep)        AS vep_rec
  WHERE vep_rec.SYMBOL IS NOT NULL
    AND vep_rec.SYMBOL <> ''
)

SELECT
  bs.variant_count                              AS number_of_variants,
  al.total_AC                                   AS total_allele_count,
  bs.total_AN                                   AS total_number_of_alleles,
  gs.distinct_gene_symbols                      AS distinct_gene_symbols,
  SAFE_DIVIDE(25406.0, bs.variant_count)        AS mutation_density_bp_per_variant
FROM basic_stats      AS bs
CROSS JOIN allele_stats AS al
CROSS JOIN gene_symbols_agg AS gs;