/* Summary statistics for gnomAD v3 genomes
   Chromosome 1, positions 55 039 447 – 55 064 852 */

WITH region_variants AS (
  SELECT
    start_position,
    AN,
    alternate_bases          -- ARRAY<STRUCT<…, vep ARRAY<STRUCT<SYMBOL …>>>>
  FROM `bigquery-public-data.gnomAD.v3_genomes__chr1`
  WHERE start_position BETWEEN 55039447 AND 55064852
),

-- number of variants and total AN in the region
variant_counts AS (
  SELECT
    COUNT(*) AS num_variants,
    SUM(AN)  AS total_AN
  FROM region_variants
),

-- total allele count (sum of AC over all alternate alleles)
allele_counts AS (
  SELECT
    SUM(alt.AC) AS total_allele_count
  FROM region_variants
  CROSS JOIN UNNEST(alternate_bases) AS alt
),

-- distinct gene symbols from VEP annotations nested inside alternate_bases
gene_symbols AS (
  SELECT
    STRING_AGG(DISTINCT ve.SYMBOL ORDER BY ve.SYMBOL) AS distinct_gene_symbols
  FROM region_variants
  CROSS JOIN UNNEST(alternate_bases) AS alt
  CROSS JOIN UNNEST(alt.vep)          AS ve
  WHERE ve.SYMBOL IS NOT NULL AND ve.SYMBOL <> ''
)

SELECT
  vc.num_variants,
  ac.total_allele_count,
  vc.total_AN,
  gs.distinct_gene_symbols,
  SAFE_DIVIDE(55064852 - 55039447 + 1, vc.num_variants) AS mutation_density
FROM variant_counts AS vc
CROSS JOIN allele_counts AS ac
CROSS JOIN gene_symbols AS gs;