WITH variant_gene AS (
    -- Variants linked to genes (per study) from LOCUS2GENE
    SELECT
        l."study_id",
        l."gene_id",
        l."chrom",
        l."pos",
        l."ref",
        l."alt"
    FROM OPEN_TARGETS_GENETICS_2.OPEN_TARGETS_GENETICS."LOCUS2GENE" l
),
gene_variant_pvals AS (
    -- Attach GWAS p-values to each variant–gene–study record
    SELECT
        vg."study_id",
        vg."gene_id",
        g."gene_name",
        sg."pval",
        sg."chrom",
        sg."pos",
        sg."ref",
        sg."alt"
    FROM variant_gene            vg
    JOIN OPEN_TARGETS_GENETICS_2.OPEN_TARGETS_GENETICS."SA_GWAS" sg
         ON  vg."study_id" = sg."study_id"
         AND vg."chrom"    = sg."chrom"
         AND vg."pos"      = sg."pos"
         AND vg."ref"      = sg."ref"
         AND vg."alt"      = sg."alt"
    LEFT JOIN OPEN_TARGETS_GENETICS_2.OPEN_TARGETS_GENETICS."GENES" g
         ON  vg."gene_id" = g."gene_id"
),
per_gene_study_min AS (
    -- For every gene within each study pick the variant with the lowest p-value
    SELECT
        "gene_id",
        "gene_name",
        "study_id",
        MIN("pval") AS "min_pval"
    FROM gene_variant_pvals
    GROUP BY
        "gene_id",
        "gene_name",
        "study_id"
),
ranked AS (
    -- Rank all gene–study minima across all studies by p-value
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY "min_pval" ASC) AS rn
    FROM per_gene_study_min
)
-- Return the top 10 genes with the smallest p-values overall
SELECT
    "gene_id",
    "gene_name",
    "study_id",
    "min_pval" AS "pval"
FROM ranked
WHERE rn <= 10
ORDER BY "min_pval" ASC;