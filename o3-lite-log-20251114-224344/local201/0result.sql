WITH RECURSIVE
filtered AS (                      -- 1. keep only 4–5 letter words starting with 'r'
    SELECT DISTINCT words AS word
    FROM word_list
    WHERE LENGTH(words) BETWEEN 4 AND 5
      AND substr(words,1,1) = 'r'
),
positions(word,pos) AS (           -- 2. generate character positions for every word
    SELECT word, 1
    FROM filtered
    UNION ALL
    SELECT word, pos + 1
    FROM positions
    WHERE pos + 1 <= LENGTH(word)
),
letters AS (                        -- 3. break each word into single-letter rows
    SELECT word,
           substr(word,pos,1) AS ch
    FROM positions
),
signatures AS (                     -- 4. create a sorted-letter “signature” per word
    SELECT l1.word,
           (
             SELECT group_concat(ch, '')
             FROM (
                 SELECT ch
                 FROM letters l2
                 WHERE l2.word = l1.word
                 ORDER BY ch
             )
           ) AS signature
    FROM letters l1
    GROUP BY l1.word
),
signature_counts AS (               -- 5. keep only signatures having ≥2 words
    SELECT signature,
           COUNT(*) AS anagram_count
    FROM signatures
    GROUP BY signature
    HAVING anagram_count > 1
)
-- 6. return first 10 qualifying words alphabetically with their anagram counts
SELECT s.word,
       sc.anagram_count
FROM signatures AS s
JOIN signature_counts AS sc
  ON s.signature = sc.signature
ORDER BY s.word
LIMIT 10;