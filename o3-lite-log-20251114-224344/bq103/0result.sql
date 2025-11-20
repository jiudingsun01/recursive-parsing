-- summary statistics for chr1 region 55,039,447 – 55,064,852 (gnomAD v3 genomes)
WITH region AS (
  SELECT *
  FROM `bigquery-public-data.gnomAD.v3_genomes__chr1`
  WHERE reference_name = 'chr1'
    AND start_position BETWEEN 55039447 AND 55064852
),
variant_metrics AS (         -- counts based on variant rows (not per-allele)
  SELECT
    COUNT(*)            AS num_variants,
    SUM(AN)             AS total_AN          -- total number of alleles
  FROM region
),
allele_metrics AS (          -- allele-level sums
  SELECT
    SUM(ab.AC) AS total_AC                    -- total alternate allele count
  FROM region r
  CROSS JOIN UNNEST(r.alternate_bases) AS ab
),
gene_symbols AS (            -- distinct gene symbols from VEP
  SELECT
    ARRAY_AGG(DISTINCT v.SYMBOL ORDER BY v.SYMBOL) AS distinct_genes
  FROM region r
  CROSS JOIN UNNEST(r.alternate_bases) AS ab
  CROSS JOIN UNNEST(ab.vep) AS v
  WHERE v.SYMBOL IS NOT NULL
        AND v.SYMBOL != ''
)
SELECT
  vm.num_variants                    AS number_of_variants,
  am.total_AC                        AS total_allele_count,
  vm.total_AN                        AS total_number_of_alleles,
  gs.distinct_genes                  AS distinct_gene_symbols,
  25406.0 / vm.num_variants          AS mutation_density          -- region length / variant count
FROM variant_metrics AS vm
CROSS JOIN allele_metrics AS am
CROSS JOIN gene_symbols  AS gs;