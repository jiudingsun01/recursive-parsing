WITH
/*----------------------------------------------------------
1.  U.S. patents with their application dates
----------------------------------------------------------*/
current_patents AS (
    SELECT
        p."id"            AS patent_id,          -- alias unquoted → PATENT_ID
        TO_DATE(a."date") AS app_date
    FROM PATENTSVIEW.PATENTSVIEW."PATENT"      p
    JOIN PATENTSVIEW.PATENTSVIEW."APPLICATION" a
          ON a."patent_id" = p."id"
         AND a."country"   = 'US'
),
/*----------------------------------------------------------
2.  Patents that belong to the CPC group(s) of interest
----------------------------------------------------------*/
cpc_patents AS (
    SELECT DISTINCT
        "patent_id" AS patent_id                -- alias unquoted → PATENT_ID
    FROM PATENTSVIEW.PATENTSVIEW."CPC_CURRENT"
    WHERE "group_id" IN ('G06F')                -- adjust CPC group(s) as necessary
),
/*----------------------------------------------------------
3.  Backward citations within 1-year window before filing
----------------------------------------------------------*/
backward AS (
    SELECT
        cp.patent_id,
        COUNT(DISTINCT uc."citation_id") AS backward_cnt_1yr
    FROM current_patents cp
    JOIN PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" uc
          ON uc."patent_id" = cp.patent_id            -- citations MADE by focal patent
    JOIN current_patents cited
          ON cited.patent_id = uc."citation_id"       -- cited patent’s filing
    WHERE cited.app_date BETWEEN DATEADD(year,-1, cp.app_date) AND cp.app_date
    GROUP BY cp.patent_id
),
/*----------------------------------------------------------
4.  Forward citations within +1 yr (filter) and +3 yrs (count)
----------------------------------------------------------*/
forward_1yr AS (
    SELECT
        cp.patent_id,
        COUNT(*) AS fwd_cnt_1yr
    FROM current_patents cp
    JOIN PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" uc
          ON uc."citation_id" = cp.patent_id          -- focal patent is BEING cited
    JOIN current_patents citing
          ON citing.patent_id = uc."patent_id"
    WHERE citing.app_date BETWEEN cp.app_date AND DATEADD(year, 1, cp.app_date)
    GROUP BY cp.patent_id
),
forward_3yr AS (
    SELECT
        cp.patent_id,
        COUNT(DISTINCT uc."patent_id") AS fwd_cnt_3yr
    FROM current_patents cp
    JOIN PATENTSVIEW.PATENTSVIEW."USPATENTCITATION" uc
          ON uc."citation_id" = cp.patent_id
    JOIN current_patents citing
          ON citing.patent_id = uc."patent_id"
    WHERE citing.app_date BETWEEN cp.app_date AND DATEADD(year, 3, cp.app_date)
    GROUP BY cp.patent_id
)
/*----------------------------------------------------------
5.  Combine all requirements and select the top result
----------------------------------------------------------*/
SELECT
    b.patent_id,
    b.backward_cnt_1yr        AS backward_citations_within_1yr,
    f3.fwd_cnt_3yr            AS forward_citations_within_3yrs
FROM cpc_patents  c
JOIN backward     b  ON b.patent_id = c.patent_id
JOIN forward_1yr  f1 ON f1.patent_id = c.patent_id      -- ensures ≥1 forward citation in +1 yr
JOIN forward_3yr  f3 ON f3.patent_id = c.patent_id
ORDER BY b.backward_cnt_1yr DESC
LIMIT 1;