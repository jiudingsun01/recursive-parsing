WITH  /* entertainers that have at most three style strengths */
e_cnt AS (
    SELECT "EntertainerID"
    FROM   "Entertainer_Styles"
    GROUP  BY "EntertainerID"
    HAVING COUNT(*) <= 3
),
/* pick the first and second strongest styles for those entertainers */
e_top2 AS (
    SELECT  es."EntertainerID",
            es."StyleID",
            ROW_NUMBER() OVER (PARTITION BY es."EntertainerID"
                               ORDER BY es."StyleStrength") AS rn
    FROM    "Entertainer_Styles" AS es
    JOIN    e_cnt              AS ec USING ("EntertainerID")
),
e_pivot AS (
    SELECT  "EntertainerID",
            MAX(CASE WHEN rn = 1 THEN "StyleID" END) AS e_style1,
            MAX(CASE WHEN rn = 2 THEN "StyleID" END) AS e_style2
    FROM    e_top2
    WHERE   rn <= 2
    GROUP BY "EntertainerID"
    HAVING  e_style2 IS NOT NULL          -- need at least two styles
),
/* customers that have at most three musical preferences */
c_cnt AS (
    SELECT "CustomerID"
    FROM   "Musical_Preferences"
    GROUP  BY "CustomerID"
    HAVING COUNT(*) <= 3
),
/* pick the first and second preferences */
c_top2 AS (
    SELECT  mp."CustomerID",
            mp."StyleID",
            ROW_NUMBER() OVER (PARTITION BY mp."CustomerID"
                               ORDER BY mp."PreferenceSeq") AS rn
    FROM    "Musical_Preferences" AS mp
    JOIN    c_cnt                AS cc USING ("CustomerID")
),
c_pivot AS (
    SELECT  "CustomerID",
            MAX(CASE WHEN rn = 1 THEN "StyleID" END) AS c_style1,
            MAX(CASE WHEN rn = 2 THEN "StyleID" END) AS c_style2
    FROM    c_top2
    WHERE   rn <= 2
    GROUP BY "CustomerID"
    HAVING  c_style2 IS NOT NULL          -- need at least two prefs
)
/* match entertainer’s first/second styles with customer’s first/second prefs (any order) */
SELECT DISTINCT
       e."EntStageName"  AS "EntertainerStageName",
       c."CustLastName"  AS "CustomerLastName"
FROM   e_pivot  AS ep
JOIN   c_pivot  AS cp
       ON (ep.e_style1 = cp.c_style1 AND ep.e_style2 = cp.c_style2)
        OR (ep.e_style1 = cp.c_style2 AND ep.e_style2 = cp.c_style1)
JOIN   "Entertainers" AS e ON e."EntertainerID" = ep."EntertainerID"
JOIN   "Customers"    AS c ON c."CustomerID"   = cp."CustomerID"
ORDER  BY e."EntStageName", c."CustLastName";