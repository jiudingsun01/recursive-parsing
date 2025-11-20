/* 1)  Identify all utility patents (application_kind = 'A') that were granted in 2010.          */
/* 2)  From every other publication, extract each cited publication number (forward-citation).    */
/* 3)  Join the sets so that we keep only citations that:                                          */
/*        • reference one of the 2010-granted patents, and                                         */
/*        • were published within 10 years of the cited patent’s filing date.                      */
/* 4)  For every 2010-granted patent, count the distinct citing-application numbers found in step */
/*     3 and keep only those having exactly one such forward citation.                            */
/* 5)  Return the number of patents that satisfy all conditions.                                   */

WITH base_patents AS (        -- patents granted in 2010 (utility patents = kind “A”)
    SELECT
        "publication_number"        AS base_pub_num,
        "application_number"        AS base_app_num,
        TO_DATE("filing_date"::TEXT , 'YYYYMMDD')  AS base_filing_dt
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "application_kind" = 'A'
      AND "grant_date" BETWEEN 20100101 AND 20101231
      AND "filing_date" IS NOT NULL
),

citing_to_cited AS (          -- explode every publication’s reference list
    SELECT
        pub."application_number"                 AS citing_app_num,
        TO_DATE(pub."publication_date"::TEXT , 'YYYYMMDD')  AS citing_pub_dt,
        cit.value:"publication_number"::STRING   AS cited_pub_num
    FROM PATENTS.PATENTS.PUBLICATIONS  AS pub,
         LATERAL FLATTEN ( INPUT => pub."citation" ) AS cit
    WHERE cit.value:"publication_number" IS NOT NULL
),

forward_citations AS (        -- keep forward citations that meet the 10-year window rule
    SELECT
        bp.base_pub_num,
        bp.base_app_num,
        COUNT( DISTINCT ctc.citing_app_num )  AS forward_cnt
    FROM base_patents          AS bp
    JOIN citing_to_cited       AS ctc
          ON ctc.cited_pub_num = bp.base_pub_num
         AND ctc.citing_pub_dt <= DATEADD( YEAR, 10, bp.base_filing_dt )   -- within 10-year window
         AND ctc.citing_pub_dt >= bp.base_filing_dt                        -- no pre-filing cites
    GROUP BY
        bp.base_pub_num,
        bp.base_app_num
    HAVING forward_cnt = 1
)

SELECT COUNT(*) AS num_utility_patents_granted_2010_with_exactly_one_forward_citation
FROM   forward_citations;