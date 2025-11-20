WITH ent AS (
    /*  Entertainers having 1-3 style strengths:
        pull their first and second strengths (StyleStrength = 1,2)  */
    SELECT
        es."EntertainerID",
        MAX(CASE WHEN es."StyleStrength" = 1 THEN es."StyleID" END) AS s1,
        MAX(CASE WHEN es."StyleStrength" = 2 THEN es."StyleID" END) AS s2
    FROM "Entertainer_Styles" AS es
    GROUP BY es."EntertainerID"
    HAVING COUNT(*) <= 3                      -- up to three strengths
       AND MAX(CASE WHEN es."StyleStrength" = 1 THEN es."StyleID" END) IS NOT NULL
       AND MAX(CASE WHEN es."StyleStrength" = 2 THEN es."StyleID" END) IS NOT NULL
),
cust AS (
    /*  Customers having 1-3 musical preferences:
        pull their first and second preferences (PreferenceSeq = 1,2) */
    SELECT
        mp."CustomerID",
        MAX(CASE WHEN mp."PreferenceSeq" = 1 THEN mp."StyleID" END) AS p1,
        MAX(CASE WHEN mp."PreferenceSeq" = 2 THEN mp."StyleID" END) AS p2
    FROM "Musical_Preferences" AS mp
    GROUP BY mp."CustomerID"
    HAVING COUNT(*) <= 3                      -- up to three preferences
       AND MAX(CASE WHEN mp."PreferenceSeq" = 1 THEN mp."StyleID" END) IS NOT NULL
       AND MAX(CASE WHEN mp."PreferenceSeq" = 2 THEN mp."StyleID" END) IS NOT NULL
),
match_pairs AS (
    /*  Match on (s1 = p1 AND s2 = p2) OR (s1 = p2 AND s2 = p1)  */
    SELECT
        e."EntertainerID",
        c."CustomerID"
    FROM ent AS e
    JOIN cust AS c
      ON (e.s1 = c.p1 AND e.s2 = c.p2)
      OR (e.s1 = c.p2 AND e.s2 = c.p1)
)
SELECT DISTINCT
       en."EntStageName",
       cu."CustLastName"
FROM   match_pairs      AS mp
JOIN   "Entertainers"   AS en ON en."EntertainerID" = mp."EntertainerID"
JOIN   "Customers"      AS cu ON cu."CustomerID"    = mp."CustomerID"
ORDER  BY en."EntStageName", cu."CustLastName";