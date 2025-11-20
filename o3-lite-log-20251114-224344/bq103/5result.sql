-- summary statistics for chr1 region 55,039,447–55,064,852 (gnomAD v3 genomes)
WITH
  region_info AS (
    -- length (inclusive) of the queried interval
    SELECT 55064852 - 55039447 + 1 AS region_length
  ),

  -- variants located in the given genomic interval
  variants AS (
    SELECT
      reference_name,
      start_position,
      end_position,
      AN,                 -- total number of alleles for the variant
      alternate_bases
    FROM `bigquery-public-data.gnomAD.v3_genomes__chr1`
    WHERE start_position BETWEEN 55039447 AND 55064852      -- inclusive range
  ),

  -- total allele count (AC is stored inside each alternate allele struct)
  allele_totals AS (
    SELECT
      SUM(IFNULL(ab.AC, 0)) AS total_allele_count
    FROM variants v
    CROSS JOIN UNNEST(v.alternate_bases) AS ab
  ),

  -- distinct gene symbols coming from VEP annotations
  gene_set AS (
    SELECT ARRAY_AGG(DISTINCT ve.SYMBOL IGNORE NULLS) AS gene_symbols
    FROM variants v
    CROSS JOIN UNNEST(v.alternate_bases) AS ab
    CROSS JOIN UNNEST(ab.vep)            AS ve
  ),

  -- basic counts per variant
  variant_stats AS (
    SELECT
      COUNT(*)           AS variant_count,
      SUM(AN)            AS total_AN
    FROM variants
  )

SELECT
  v.variant_count                              AS number_of_variants,
  a.total_allele_count                         AS total_allele_count,
  v.total_AN                                   AS total_number_of_alleles,
  g.gene_symbols                               AS distinct_gene_symbols,
  r.region_length / v.variant_count            AS mutation_density
FROM variant_stats v
CROSS JOIN allele_totals a
CROSS JOIN gene_set g
CROSS JOIN region_info r;