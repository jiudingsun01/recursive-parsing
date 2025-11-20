WITH interest_max AS (
    /* 1.  Find the highest composition value (and its month) for every interest_id */
    SELECT
        interest_id,
        month_year,
        composition
    FROM (
        SELECT
            interest_id,
            month_year,
            composition,
            ROW_NUMBER() OVER (
                PARTITION BY interest_id
                ORDER BY composition DESC, month_year   /* pick the first month if ties */
            ) AS rn
        FROM interest_metrics
    )
    WHERE rn = 1
),
/* 2.  Pick the 10 largest of those maxima */
top_10 AS (
    SELECT
        interest_id,
        month_year,
        composition,
        'Top 10' AS grp
    FROM interest_max
    ORDER BY composition DESC
    LIMIT 10
),
/* 3.  Pick the 10 smallest of those maxima */
bottom_10 AS (
    SELECT
        interest_id,
        month_year,
        composition,
        'Bottom 10' AS grp
    FROM interest_max
    ORDER BY composition ASC
    LIMIT 10
)
/* 4.  Combine and present the requested information */
SELECT
    tb.month_year  AS "time",
    imap.interest_name,
    ROUND(tb.composition, 4) AS composition
FROM (
    SELECT * FROM top_10
    UNION ALL
    SELECT * FROM bottom_10
) tb
JOIN interest_map AS imap
  ON tb.interest_id = imap.id
ORDER BY 
    CASE tb.grp WHEN 'Top 10' THEN 1 ELSE 2 END,  /* show Top 10 first */
    tb.composition DESC;                           /* within each group keep order */