WITH focal AS (  -- 1)  US-granted B2 patents between 2015-2018
    SELECT 
        "publication_number"
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "kind_code" = 'B2'
      AND "grant_date" BETWEEN 20150101 AND 20181231
), 

cited_list AS (  -- 2)  backward citations (publication numbers) of each focal patent
    SELECT  
        f."publication_number"      AS focal_pub,
        cit.value:"publication_number"::STRING  AS cited_pub
    FROM focal f
    JOIN PATENTS.PATENTS.PUBLICATIONS p
          ON p."publication_number" = f."publication_number"
    ,    LATERAL FLATTEN( INPUT => p."citation") cit
    WHERE cit.value:"publication_number" IS NOT NULL
), 

citation_ipc AS (  -- 3)  4-digit IPC codes of cited patents
    SELECT  
        cl.focal_pub,
        SUBSTR(ipc_item.value:"code"::STRING,1,4)  AS ipc4
    FROM cited_list cl
    JOIN PATENTS.PATENTS.PUBLICATIONS cited
          ON cited."publication_number" = cl.cited_pub
    ,    LATERAL FLATTEN( INPUT => cited."ipc") ipc_item
    WHERE ipc_item.value:"code" IS NOT NULL
), 

ipc_counts AS (  -- 4)  counts of each distinct 4-digit IPC among cited patents
    SELECT  
        focal_pub,
        ipc4,
        COUNT(*) AS cnt
    FROM citation_ipc
    GROUP BY focal_pub, ipc4
), 

orig_components AS (  -- 5)  prepare components for originality formula
    SELECT  
        focal_pub,
        SUM( cnt * cnt )        AS sum_sq,
        SUM( cnt )              AS total_cnt
    FROM ipc_counts
    GROUP BY focal_pub
), 

originality AS (  -- 6)  compute originality score
    SELECT  
        focal_pub                       AS "publication_number",
        1 - ( sum_sq::FLOAT / ( total_cnt::FLOAT * total_cnt::FLOAT ) )  AS "originality_score"
    FROM orig_components
    WHERE total_cnt > 0
)

-- 7)  patent with highest originality
SELECT 
    "publication_number",
    "originality_score"
FROM originality
ORDER BY "originality_score" DESC
LIMIT 1;