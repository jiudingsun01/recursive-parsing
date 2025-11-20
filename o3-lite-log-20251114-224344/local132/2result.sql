WITH EntStyles AS (
    /* entertainers with no more than 3 styles
       and having both first- and second-strongest styles                */
    SELECT
        e."EntertainerID",
        e."EntStageName",
        MAX(CASE WHEN es."StyleStrength" = 1 THEN es."StyleID" END) AS Style1,
        MAX(CASE WHEN es."StyleStrength" = 2 THEN es."StyleID" END) AS Style2
    FROM "Entertainers"        AS e
    JOIN "Entertainer_Styles"  AS es
          ON e."EntertainerID" = es."EntertainerID"
    GROUP BY e."EntertainerID", e."EntStageName"
    HAVING COUNT(*) <= 3
       AND MAX(CASE WHEN es."StyleStrength" = 1 THEN es."StyleID" END) IS NOT NULL
       AND MAX(CASE WHEN es."StyleStrength" = 2 THEN es."StyleID" END) IS NOT NULL
),
CustPrefs AS (
    /* customers with no more than 3 preferences
       and having both 1st and 2nd preferences                             */
    SELECT
        c."CustomerID",
        c."CustLastName",
        MAX(CASE WHEN mp."PreferenceSeq" = 1 THEN mp."StyleID" END) AS Pref1,
        MAX(CASE WHEN mp."PreferenceSeq" = 2 THEN mp."StyleID" END) AS Pref2
    FROM "Customers"            AS c
    JOIN "Musical_Preferences"  AS mp
          ON c."CustomerID" = mp."CustomerID"
    GROUP BY c."CustomerID", c."CustLastName"
    HAVING COUNT(*) <= 3
       AND MAX(CASE WHEN mp."PreferenceSeq" = 1 THEN mp."StyleID" END) IS NOT NULL
       AND MAX(CASE WHEN mp."PreferenceSeq" = 2 THEN mp."StyleID" END) IS NOT NULL
)
SELECT DISTINCT
       es."EntStageName",
       cp."CustLastName"
FROM EntStyles AS es
JOIN CustPrefs AS cp
  ON (es.Style1 = cp.Pref1 AND es.Style2 = cp.Pref2)
   OR (es.Style1 = cp.Pref2 AND es.Style2 = cp.Pref1);