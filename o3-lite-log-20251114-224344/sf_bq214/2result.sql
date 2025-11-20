/* 1)  Identify all U.S. utility patents (kind-code B2) granted
       between 2010-2014.                                                */
WITH cand AS (      /* candidate focal patents                          */
    SELECT  "publication_number"          AS pub_num,
            "filing_date"
    FROM    PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS
    WHERE   "country_code"     = 'US'
      AND   "kind_code"        = 'B2'
      AND   "application_kind" = 'A'          -- utility patent
      AND   "grant_date" BETWEEN 20100101 AND 20141231
      AND   "filing_date"      > 0
), fwd_ct AS (      /* count forward citations within 31 days            */
    SELECT  c.pub_num,
            COUNT(*) AS fwd_cite_within_month
    FROM    cand                         c
    JOIN    PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS q
              ON q."filing_date"
                 BETWEEN c."filing_date" AND c."filing_date" + 31
          ,  LATERAL FLATTEN(INPUT => q."citation") cit
    WHERE   cit.value:"publication_number"::STRING = c.pub_num
    GROUP BY c.pub_num
), top_patent AS (  /* patent with the most early forward citations      */
    SELECT  fc.pub_num,
            fc.fwd_cite_within_month
    FROM    fwd_ct fc
    ORDER BY fc.fwd_cite_within_month DESC, fc.pub_num
    LIMIT   1
), target_info AS ( /* add filing date & year                            */
    SELECT  tp.pub_num,
            tp.fwd_cite_within_month,
            p."filing_date",
            FLOOR(p."filing_date"/10000)::INT AS filing_year
    FROM    top_patent tp
    JOIN    PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p
              ON p."publication_number" = tp.pub_num
), sim_list AS (    /* similarity list from Google embeddings            */
    SELECT  ti.pub_num                              AS target_pub,
            f.value:"publication_number"::STRING    AS sim_pub,
            f.index                                 AS sim_rank,
            ti.filing_year
    FROM    target_info ti
    JOIN    PATENTS_GOOGLE.PATENTS_GOOGLE.ABS_AND_EMB ae
              ON ae."publication_number" = ti.pub_num,
            LATERAL FLATTEN(INPUT => ae."similar") f
), sim_same_year AS (  /* similar patents having same filing year        */
    SELECT  sl.sim_pub,
            sl.sim_rank
    FROM    sim_list sl
    JOIN    PATENTS_GOOGLE.PATENTS_GOOGLE.PUBLICATIONS p2
              ON p2."publication_number" = sl.sim_pub
    WHERE   FLOOR(p2."filing_date"/10000)::INT = sl.filing_year
      AND   sl.sim_pub <> sl.target_pub
    ORDER BY sl.sim_rank
    LIMIT   1
)
/* 2)  Final result                                                      */
SELECT  ti.pub_num  AS "TOP_PUBLICATION_NUMBER",
        ti.fwd_cite_within_month AS "FORWARD_CITATIONS_WITHIN_MONTH",
        ss.sim_pub AS "MOST_SIMILAR_PUBLICATION_NUMBER_SAME_YEAR"
FROM    target_info      ti
LEFT JOIN sim_same_year  ss
       ON 1 = 1;