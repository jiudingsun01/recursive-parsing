SELECT
  start_position
FROM
  `bigquery-public-data.gnomAD.v2_1_1_genomes__chr17`,
  UNNEST(alternate_bases) AS alt,
  UNNEST(vep) AS vep_ann
WHERE
  reference_name = '17'
  AND reference_bases = 'C'
  AND alt.alt = 'T'
  AND vep_ann.SYMBOL = 'BRCA1'
  AND vep_ann.Consequence LIKE '%missense_variant%'
GROUP BY
  start_position
ORDER BY
  start_position