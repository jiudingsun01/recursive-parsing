WITH first_info AS (
    /* Earliest term-start date (and its state / year) for every legislator */
    SELECT lt.id_bioguide,
           lt.state,
           lt.term_start                               AS first_start,
           CAST(substr(lt.term_start,1,4) AS INTEGER)  AS first_year
    FROM legislators_terms lt
    JOIN (
        SELECT id_bioguide,
               MIN(term_start) AS first_start
        FROM legislators_terms
        GROUP BY id_bioguide
    ) fs
      ON fs.id_bioguide = lt.id_bioguide
     AND lt.term_start  = fs.first_start
),
/* Offsets (years after first start) we must check */
offsets(offset) AS (VALUES (0),(2),(4),(6),(8),(10)),
targets AS (
    /* One row per legislator per checkpoint date (31-Dec of target year) */
    SELECT fi.id_bioguide,
           fi.state,
           o.offset,
           printf('%04d-12-31', fi.first_year + o.offset) AS target_date
    FROM first_info fi
    CROSS JOIN offsets o
),
retained AS (
    /* Legislators who are serving on the checkpoint date */
    SELECT  t.state,
            CASE WHEN LOWER(l.gender) LIKE 'f%' THEN 'F' ELSE 'M' END AS gender,
            t.offset,
            t.id_bioguide
    FROM targets t
    JOIN legislators_terms lt
      ON lt.id_bioguide = t.id_bioguide
     AND lt.term_start <= t.target_date
     AND (lt.term_end IS NULL OR lt.term_end >= t.target_date)
    JOIN legislators l
      ON l.id_bioguide = t.id_bioguide
    WHERE LOWER(l.gender) IN ('m','f')
),
retention_counts AS (
    /* # retained by state, gender, and offset */
    SELECT state,
           gender,
           offset,
           COUNT(DISTINCT id_bioguide) AS retained_cnt
    FROM retained
    GROUP BY state, gender, offset
),
eligible_state_gender AS (
    /* State-gender pairs with non-zero retention at ALL six offsets */
    SELECT state,
           gender
    FROM retention_counts
    WHERE retained_cnt > 0
    GROUP BY state, gender
    HAVING COUNT(DISTINCT offset) = 6
),
states_both_genders AS (
    /* States where both genders satisfy the rule */
    SELECT state
    FROM eligible_state_gender
    GROUP BY state
    HAVING COUNT(DISTINCT gender) = 2
)
SELECT state AS state_abbreviation
FROM states_both_genders
ORDER BY state_abbreviation;