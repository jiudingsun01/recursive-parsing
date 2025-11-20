-- summary statistics for gnomAD v3 genomes on chr1, region 55,039,447–55,064,852
WITH
-- variant–level data in the queried region
region_variants AS (
  SELECT
    start_position,
    AN,
    alternate_bases
  FROM `bigquery-public-data.gnomAD.v3_genomes__chr1`
  WHERE start_position BETWEEN 55039447 AND 55064852
),

-- total allele count (sum of AC across all alternate alleles)
allele_counts AS (
  SELECT
    SUM(alt.AC) AS total_allele_count
  FROM region_variants
  CROSS JOIN UNNEST(alternate_bases) AS alt
),

-- distinct gene symbols from VEP annotations
gene_list AS (
  SELECT
    ARRAY_AGG(DISTINCT vep_entry.SYMBOL IGNORE NULLS) AS gene_symbols
  FROM region_variants
  CROSS JOIN UNNEST(alternate_bases) AS alt
  CROSS JOIN UNNEST(alt.vep)        AS vep_entry
),

-- basic counts (number of variants and total AN)
variant_stats AS (
  SELECT
    COUNT(*)             AS num_variants,
    SUM(AN)              AS total_an
  FROM region_variants
)

-- final assembled summary
SELECT
  v.num_variants,
  a.total_allele_count,
  v.total_an,
  g.gene_symbols,
  -- region length (inclusive) / number of variants
  (CAST(55064852 - 55039447 + 1 AS FLOAT64) / v.num_variants) AS mutation_density_bp_per_variant
FROM variant_stats v
CROSS JOIN allele_counts a
CROSS JOIN gene_list g;