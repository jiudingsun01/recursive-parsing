-- Summary statistics for variants on chr1 between positions 55,039,447 and 55,064,852
WITH variants AS (
  SELECT *
  FROM `bigquery-public-data.gnomAD.v3_genomes__chr1`
  WHERE start_position BETWEEN 55039447 AND 55064852
),
allele_counts AS (
  SELECT
    SUM(ab.AC) AS total_allele_count
  FROM variants v
  CROSS JOIN UNNEST(v.alternate_bases) AS ab
),
gene_symbols AS (
  SELECT
    ARRAY_AGG(DISTINCT vep.SYMBOL ORDER BY vep.SYMBOL) AS gene_symbols
  FROM variants v
  CROSS JOIN UNNEST(v.alternate_bases) AS ab
  CROSS JOIN UNNEST(ab.vep) AS vep
  WHERE vep.SYMBOL IS NOT NULL
)
SELECT
  (SELECT COUNT(*) FROM variants)                                         AS number_of_variants,
  allele_counts.total_allele_count                                        AS total_allele_count,
  (SELECT SUM(AN) FROM variants)                                          AS total_number_of_alleles,
  gene_symbols.gene_symbols                                               AS distinct_gene_symbols,
  ( (55064852 - 55039447 + 1) * 1.0 ) / (SELECT COUNT(*) FROM variants)   AS mutation_density
FROM allele_counts, gene_symbols;