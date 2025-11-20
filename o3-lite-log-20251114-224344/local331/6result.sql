WITH ordered AS (
    -- put all page-views in chronological order inside each session
    SELECT
        session,
        path,
        datetime(stamp) AS ts,
        ROW_NUMBER() OVER (PARTITION BY session ORDER BY datetime(stamp)) AS rn
    FROM activity_log
    WHERE path IS NOT NULL
),
triples AS (
    -- current row = 3rd page, the two rows right before it must both be "/detail"
    SELECT
        a.path AS third_page
    FROM ordered AS a
    JOIN ordered AS b
      ON a.session = b.session
     AND b.rn      = a.rn - 1
    JOIN ordered AS c
      ON a.session = c.session
     AND c.rn      = a.rn - 2
    WHERE b.path = '/detail'
      AND c.path = '/detail'
)
SELECT
    third_page            AS page_after_two_details,
    COUNT(*)              AS cnt
FROM triples
GROUP BY third_page
ORDER BY cnt DESC, third_page
LIMIT 3;