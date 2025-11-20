-- Summary statistics for gnomAD v3 variants on chr1
-- Region: 55,039,447-55,064,852  (length = 25,406 bp)

WITH alt AS (
  -- Break each record into one row per alternate allele
  SELECT
    t.start_position,
    t.end_position,
    t.AN,                   -- total alleles sequenced at this site
    ab.AC        AS AC,     -- allele count for this alternate allele
    ab.vep       AS vep_arr -- VEP annotations (array)
  FROM `bigquery-public-data.gnomAD.v3_genomes__chr1` AS t
  CROSS JOIN UNNEST(t.alternate_bases) AS ab
  WHERE
    t.reference_name = 'chr1'
    AND t.start_position BETWEEN 55039447 AND 55064852
),

variant_level AS (
  -- Re-aggregate to the variant level (one row per genomic position)
  SELECT
    start_position,
    end_position,
    AN,
    SUM(AC) AS variant_AC,
    ARRAY_AGG(DISTINCT v.SYMBOL IGNORE NULLS) AS gene_syms
  FROM alt
  LEFT JOIN UNNEST(alt.vep_arr) AS v ON TRUE
  GROUP BY start_position, end_position, AN
),

all_genes AS (
  -- Flat list of unique gene symbols
  SELECT DISTINCT g AS gene_symbol
  FROM variant_level, UNNEST(gene_syms) AS g
)

SELECT
  COUNT(*)                          AS number_of_variants,
  SUM(variant_AC)                   AS total_allele_count,
  SUM(AN)                           AS total_number_of_alleles,
  ARRAY_TO_STRING(
      ARRAY(SELECT gene_symbol FROM all_genes ORDER BY gene_symbol), ', '
  )                                 AS distinct_gene_symbols,
  25406.0 / COUNT(*)                AS mutation_density_bp_per_variant
FROM variant_level;