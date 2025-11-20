WITH Ent AS (
    SELECT 
        e.EntertainerID,
        e.EntStageName,
        MAX(CASE WHEN es.StyleStrength = 1 THEN es.StyleID END) AS ent_style1,
        MAX(CASE WHEN es.StyleStrength = 2 THEN es.StyleID END) AS ent_style2,
        COUNT(*) AS style_cnt
    FROM Entertainers AS e
    JOIN Entertainer_Styles AS es
          ON e.EntertainerID = es.EntertainerID
    GROUP BY e.EntertainerID
    HAVING style_cnt <= 3
       AND ent_style1 IS NOT NULL
       AND ent_style2 IS NOT NULL
), Cust AS (
    SELECT 
        c.CustomerID,
        c.CustLastName,
        MAX(CASE WHEN mp.PreferenceSeq = 1 THEN mp.StyleID END) AS cust_pref1,
        MAX(CASE WHEN mp.PreferenceSeq = 2 THEN mp.StyleID END) AS cust_pref2,
        COUNT(*) AS pref_cnt
    FROM Customers AS c
    JOIN Musical_Preferences AS mp
          ON c.CustomerID = mp.CustomerID
    GROUP BY c.CustomerID
    HAVING pref_cnt <= 3
       AND cust_pref1 IS NOT NULL
       AND cust_pref2 IS NOT NULL
)
SELECT DISTINCT
       Ent.EntStageName,
       Cust.CustLastName
FROM   Ent
JOIN   Cust
     ON (Ent.ent_style1 = Cust.cust_pref1 AND Ent.ent_style2 = Cust.cust_pref2)
     OR (Ent.ent_style1 = Cust.cust_pref2 AND Ent.ent_style2 = Cust.cust_pref1);