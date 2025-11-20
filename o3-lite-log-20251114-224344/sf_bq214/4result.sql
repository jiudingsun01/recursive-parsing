/*  --------------------------------------------------------------------
    STEP PLAN
    1.  focal :  US utility patents (kind B2) granted 2010-2014
                 – keep only those whose filing-date parses to a real DATE.
    2.  cit_counts :  for each focal patent count forward citations (from
        ABS_AND_EMB.CITED_BY) whose own filing-date is within 31 days after
        the focal’s filing-date.
    3.  winner :  focal patent with the largest such count.
    4.  winner_vec :  add its embedding vector.
    5.  candidates :  every other patent filed in the same calendar year
        (embedding available, any country / kind).
    6.  similarities :  dot-product between winner’s vector and each
        candidate’s vector.
    7.  best_similar :  candidate with the highest similarity score.
    8.  Final SELECT.
------------------------------------------------------------------------ */

WITH focal AS (
    SELECT
        p."publication_number",
        TRY_TO_DATE(p."filing_date"::STRING, 'YYYYMMDD') AS filing_dt
    FROM PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
    WHERE p."country_code"     = 'US'
      AND p."kind_code"        = 'B2'
      AND p."application_kind" = 'A'
      AND p."grant_date"       BETWEEN 20100101 AND 20141231
      AND p."filing_date"      IS NOT NULL
      AND p."filing_date"      > 0
      AND TRY_TO_DATE(p."filing_date"::STRING, 'YYYYMMDD') IS NOT NULL
),
cit_counts AS (
    SELECT
        f."publication_number"                              AS winner_candidate,
        COUNT(*)                                            AS forward_citations_1m
    FROM focal            f
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB ae
         ON ae."publication_number" = f."publication_number"
    ,  LATERAL FLATTEN(input => ae."cited_by") cb
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS pc
         ON pc."publication_number" = cb.value:"publication_number"::STRING
    WHERE pc."filing_date" IS NOT NULL
      AND pc."filing_date" > 0
      AND TRY_TO_DATE(pc."filing_date"::STRING,'YYYYMMDD') IS NOT NULL
      AND TRY_TO_DATE(pc."filing_date"::STRING,'YYYYMMDD')
              BETWEEN f.filing_dt
                  AND DATEADD(day,31,f.filing_dt)
    GROUP BY f."publication_number"
),
winner AS (
    SELECT
        f."publication_number",
        f.filing_dt,
        YEAR(f.filing_dt)                      AS filing_year,
        cc.forward_citations_1m
    FROM focal f
    JOIN cit_counts cc
      ON cc.winner_candidate = f."publication_number"
    QUALIFY ROW_NUMBER() OVER (ORDER BY cc.forward_citations_1m DESC,
                                      f."publication_number") = 1
),
winner_vec AS (
    SELECT
        w.*,
        ae."embedding_v1"                      AS w_vec
    FROM winner w
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB ae
      ON ae."publication_number" = w."publication_number"
),
candidates AS (
    SELECT
        w."publication_number"                 AS winner_pub,
        w.forward_citations_1m,
        p2."publication_number"                AS cand_pub,
        ae2."embedding_v1"                     AS c_vec,
        w.w_vec
    FROM winner_vec w
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p2
      ON YEAR(TRY_TO_DATE(p2."filing_date"::STRING,'YYYYMMDD')) = w.filing_year
    JOIN PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB ae2
      ON ae2."publication_number" = p2."publication_number"
    WHERE p2."publication_number" <> w."publication_number"
      AND p2."filing_date" IS NOT NULL
      AND p2."filing_date" > 0
      AND ae2."embedding_v1" IS NOT NULL
),
similarities AS ( -- compute dot-product via FLATTEN alignment
    SELECT
        c.winner_pub,
        c.forward_citations_1m,
        c.cand_pub,
        SUM(wf.value::FLOAT * cf.value::FLOAT)   AS sim_score
    FROM candidates c,
         LATERAL FLATTEN(input => c.w_vec) wf,
         LATERAL FLATTEN(input => c.c_vec) cf
    WHERE wf.index = cf.index
    GROUP BY c.winner_pub, c.forward_citations_1m, c.cand_pub
),
best_similar AS (
    SELECT *
    FROM similarities
    QUALIFY ROW_NUMBER() OVER (ORDER BY sim_score DESC, cand_pub) = 1
)
SELECT
    bs.winner_pub                    AS "MOST_CITED_PATENT",
    bs.forward_citations_1m          AS "FORWARD_CITATIONS_WITHIN_1_MONTH",
    bs.cand_pub                      AS "MOST_SIMILAR_PATENT_SAME_YEAR",
    bs.sim_score                     AS "SIMILARITY_SCORE_DOT_PRODUCT"
FROM best_similar bs;