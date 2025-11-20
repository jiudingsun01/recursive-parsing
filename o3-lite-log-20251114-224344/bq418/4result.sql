/*---------------------------------------------------------------
   Identify the three lowest-level Homo sapiens Reactome pathways
   (TAS evidence) that are most strongly associated (χ² statistic)
   with high-affinity Sorafenib targets
----------------------------------------------------------------*/
WITH
/* 1. Sorafenib Targetome drug IDs                                   */
sorafenib_drugs AS (
  SELECT DISTINCT drugID
  FROM `isb-cgc-bq.targetome_versioned.drug_synonyms_v1`
  WHERE LOWER(synonym) = 'sorafenib'
),

/* 2. High-affinity Sorafenib targets (by UniProt ID)                */
sora_targets AS (
  SELECT DISTINCT i.target_uniprotID
  FROM `isb-cgc-bq.targetome_versioned.interactions_v1`  AS i
  JOIN sorafenib_drugs                                   AS d
    ON d.drugID = i.drugID
  JOIN `isb-cgc-bq.targetome_versioned.experiments_v1`   AS e
    ON e.expID = i.expID
  WHERE i.targetSpecies = 'Homo sapiens'
    AND i.target_uniprotID IS NOT NULL
    AND e.exp_assayValueMedian IS NOT NULL
    AND e.exp_assayValueMedian <= 100
    AND (e.exp_assayValueLow  <= 100 OR e.exp_assayValueLow  IS NULL)
    AND (e.exp_assayValueHigh <= 100 OR e.exp_assayValueHigh IS NULL)
),

/* 3. Lowest-level Homo sapiens Reactome pathways                     */
lowest_human_paths AS (
  SELECT stable_id
  FROM `isb-cgc-bq.reactome_versioned.pathway_v77`
  WHERE species = 'Homo sapiens'
    AND lowest_level = TRUE
),

/* 4. Physical entities linked to TAS-supported lowest-level paths    */
tas_pe_path AS (
  SELECT ptp.pe_stable_id,
         ptp.pathway_stable_id AS pathway_id
  FROM `isb-cgc-bq.reactome_versioned.pe_to_pathway_v77` AS ptp
  WHERE ptp.evidence_code = 'TAS'
    AND ptp.pathway_stable_id IN (SELECT stable_id FROM lowest_human_paths)
),

/* 5. Map UniProt IDs to pathways                                    */
prot_path AS (
  SELECT DISTINCT
         pe.uniprot_id                        AS uniprot_id,
         tp.pathway_id
  FROM `isb-cgc-bq.reactome_versioned.physical_entity_v77` AS pe
  JOIN tas_pe_path                                         AS tp
    ON tp.pe_stable_id = pe.stable_id
  WHERE pe.uniprot_id IS NOT NULL
),

/* 6. Flag proteins that are high-affinity Sorafenib targets         */
flagged_prot_path AS (
  SELECT
    pp.uniprot_id,
    pp.pathway_id,
    IF(st.target_uniprotID IS NULL, 0, 1) AS is_sora_target
  FROM prot_path       AS pp
  LEFT JOIN sora_targets AS st
    ON st.target_uniprotID = pp.uniprot_id
),

/* 7. Counts inside each pathway                                     */
path_counts AS (
  SELECT
    pathway_id,
    COUNTIF(is_sora_target = 1) AS t_in,
    COUNTIF(is_sora_target = 0) AS nt_in
  FROM flagged_prot_path
  GROUP BY pathway_id
),

/* 8. Universe totals (proteins found in ANY TAS lowest-level path)  */
universe_tot AS (
  SELECT
    COUNTIF(is_sora_target = 1) AS t_tot,
    COUNTIF(is_sora_target = 0) AS nt_tot
  FROM (
    SELECT DISTINCT
           uniprot_id,
           IF(uniprot_id IN (SELECT * FROM sora_targets), 1, 0) AS is_sora_target
    FROM prot_path
  )
),

/* 9. Prepare contingency tables for χ²                             */
chi_prep AS (
  SELECT
    pc.pathway_id,
    pc.t_in,
    pc.nt_in,
    (ut.t_tot  - pc.t_in)  AS t_out,
    (ut.nt_tot - pc.nt_in) AS nt_out,
    (pc.t_in + pc.nt_in)                    AS col_in,
    (ut.t_tot + ut.nt_tot) -
      (pc.t_in + pc.nt_in)                 AS col_out,
    ut.t_tot                                AS row_t,
    ut.nt_tot                               AS row_nt
  FROM path_counts AS pc
  CROSS JOIN universe_tot AS ut
),

/* 10. Compute χ² statistic                                          */
chi_sq AS (
  SELECT
    pathway_id,
    t_in,
    t_out,
    nt_in,
    nt_out,
    SAFE_DIVIDE(POW(t_in  - (row_t  * col_in)/(row_t+row_nt),2),
                (row_t  * col_in)/(row_t+row_nt)) +
    SAFE_DIVIDE(POW(t_out - (row_t  * col_out)/(row_t+row_nt),2),
                (row_t  * col_out)/(row_t+row_nt)) +
    SAFE_DIVIDE(POW(nt_in - (row_nt* col_in)/(row_t+row_nt),2),
                (row_nt * col_in)/(row_t+row_nt)) +
    SAFE_DIVIDE(POW(nt_out- (row_nt* col_out)/(row_t+row_nt),2),
                (row_nt * col_out)/(row_t+row_nt)) AS chi2
  FROM chi_prep
)

/* 11. Return top 3 pathways                                          */
SELECT
  c.pathway_id                       AS pathway_stable_id,
  p.name                             AS pathway_name,
  c.t_in   AS targets_in_pathway,
  c.t_out  AS targets_outside_pathway,
  c.nt_in  AS nontargets_in_pathway,
  c.nt_out AS nontargets_outside_pathway,
  c.chi2   AS chi_squared
FROM chi_sq AS c
JOIN `isb-cgc-bq.reactome_versioned.pathway_v77` AS p
  ON p.stable_id = c.pathway_id
ORDER BY chi_squared DESC
LIMIT 3;