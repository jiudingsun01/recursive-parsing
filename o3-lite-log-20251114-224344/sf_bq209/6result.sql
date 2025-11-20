WITH patents_2010 AS (    -- utility patents (kind 'A') granted in 2010
    SELECT  pub."publication_number",
            pub."application_number",
            TRY_TO_DATE(pub."filing_date"::STRING , 'YYYYMMDD')      AS filing_dt,
            DATEADD(year , 10 ,
                     TRY_TO_DATE(pub."filing_date"::STRING , 'YYYYMMDD')) AS window_end
    FROM    PATENTS.PATENTS.PUBLICATIONS  pub
    WHERE   pub."application_kind" = 'A'                      -- utility patent applications
      AND   pub."grant_date" BETWEEN 20100101 AND 20101231    -- granted in 2010
      AND   TRY_TO_DATE(pub."filing_date"::STRING , 'YYYYMMDD') IS NOT NULL
),

forward_citations AS (        -- all forward citations to the above patents
    SELECT  fc.cited_pub                     AS cited_publication,
            fc.citer_app                     AS citing_application
    FROM    patents_2010  p
    JOIN   (   -- unpack every citation in the corpus
                SELECT  citer."application_number"                       AS citer_app,
                        TRY_TO_DATE(citer."publication_date"::STRING,
                                    'YYYYMMDD')                          AS citer_pub_dt,
                        f.value:"publication_number"::STRING             AS cited_pub
                FROM    PATENTS.PATENTS.PUBLICATIONS  citer,
                        LATERAL FLATTEN(input => citer."citation") f
                WHERE   TRY_TO_DATE(citer."publication_date"::STRING,
                                      'YYYYMMDD') IS NOT NULL
            )  fc
        ON  fc.cited_pub = p."publication_number"
        AND fc.citer_pub_dt BETWEEN p.filing_dt AND p.window_end         -- within 10-year window
),

counts AS (                    -- forward-citation count per patent
    SELECT  cited_publication,
            COUNT(DISTINCT citing_application) AS fwd_ct
    FROM    forward_citations
    GROUP BY cited_publication
)

SELECT  COUNT(*)  AS num_utility_patents_with_1_forward_citation
FROM    patents_2010 p
LEFT JOIN counts c
       ON p."publication_number" = c.cited_publication
WHERE   NVL(c.fwd_ct, 0) = 1;