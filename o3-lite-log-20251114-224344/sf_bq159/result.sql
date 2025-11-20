WITH clinical AS (  -- BRCA patients with known histological type
    SELECT DISTINCT
        "bcr_patient_barcode"           AS "ParticipantBarcode",
        "histological_type"             AS "hist_type"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."CLINICAL_PANCAN_PATIENT_WITH_FOLLOWUP_FILTERED"
    WHERE "acronym" = 'BRCA'
      AND "histological_type" IS NOT NULL
), 

cdh1_mut AS (       -- reliable CDH1 mutation calls (FILTER = 'PASS')
    SELECT DISTINCT
        "ParticipantBarcode"
    FROM PANCANCER_ATLAS_1.PANCANCER_ATLAS_FILTERED."MC3_MAF_V5_ONE_PER_TUMOR_SAMPLE"
    WHERE "Study" = 'BRCA'
      AND "Hugo_Symbol" = 'CDH1'
      AND "FILTER" = 'PASS'
), 

patient_status AS ( -- combine clinical + mutation, flag mutated vs wild-type
    SELECT
        c."hist_type",
        CASE 
            WHEN m."ParticipantBarcode" IS NOT NULL THEN 'Mutated'
            ELSE 'WildType'
        END                                              AS "mutation_status"
    FROM clinical c
    LEFT JOIN cdh1_mut m
      ON c."ParticipantBarcode" = m."ParticipantBarcode"
), 

obs_counts AS (     -- observed counts per histology × mutation status
    SELECT
        "hist_type",
        "mutation_status",
        COUNT(*)::FLOAT                                 AS "obs"
    FROM patient_status
    GROUP BY
        "hist_type",
        "mutation_status"
), 

row_tot AS (        -- totals per histology
    SELECT
        "hist_type",
        SUM("obs")                                     AS "row_total"
    FROM obs_counts
    GROUP BY "hist_type"
), 

col_tot AS (        -- totals per mutation status
    SELECT
        "mutation_status",
        SUM("obs")                                     AS "col_total"
    FROM obs_counts
    GROUP BY "mutation_status"
), 

grand_tot AS (      -- grand total
    SELECT SUM("obs") AS "gt" FROM obs_counts
), 

filtered_obs AS (   -- exclude histologies / statuses with marginal totals ≤ 10
    SELECT 
        o.*
    FROM obs_counts o
    JOIN row_tot r   ON o."hist_type" = r."hist_type"
    JOIN col_tot c   ON o."mutation_status" = c."mutation_status"
    WHERE r."row_total"  > 10
      AND c."col_total"  > 10
), 

row_tot_f AS (      -- row totals after filtering
    SELECT
        "hist_type",
        SUM("obs") AS "row_total"
    FROM filtered_obs
    GROUP BY "hist_type"
), 

col_tot_f AS (      -- column totals after filtering
    SELECT
        "mutation_status",
        SUM("obs") AS "col_total"
    FROM filtered_obs
    GROUP BY "mutation_status"
), 

grand_tot_f AS (    -- grand total after filtering
    SELECT SUM("obs") AS "gt" FROM filtered_obs
), 

chi_sq AS (         -- compute chi-square statistic
    SELECT
        SUM( POWER(f."obs" - (rt."row_total" * ct."col_total") / gt."gt", 2)
             / ((rt."row_total" * ct."col_total") / gt."gt") )            AS "chi_square_value"
    FROM filtered_obs f
    JOIN row_tot_f rt ON f."hist_type" = rt."hist_type"
    JOIN col_tot_f ct ON f."mutation_status" = ct."mutation_status"
    CROSS JOIN grand_tot_f gt
)

SELECT 
    "chi_square_value"
FROM chi_sq;