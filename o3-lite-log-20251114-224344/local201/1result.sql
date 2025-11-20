WITH
-- keep only 4-5 character words
filtered AS (
  SELECT words
  FROM word_list
  WHERE length(words) BETWEEN 4 AND 5
),

-- break every word into its characters (recursive CTE)
letters(word, len, pos, ch) AS (
  SELECT
      words,
      length(words)            AS len,
      1                        AS pos,
      substr(words,1,1)        AS ch
  FROM filtered
  UNION ALL
  SELECT
      word,
      len,
      pos + 1,
      substr(word, pos + 1, 1) AS ch
  FROM letters
  WHERE pos + 1 <= len
),

-- build a canonical “signature’’ for each word by alphabetically sorting its letters
signatures AS (
  SELECT
      word,
      len,
      (
        SELECT group_concat(ch, '')
        FROM (SELECT ch
              FROM letters l2
              WHERE l2.word = l1.word
              ORDER BY ch)
      ) AS sig
  FROM letters AS l1
  GROUP BY word, len
),

-- count how many words share the same signature (i.e., are anagrams)
sig_counts AS (
  SELECT
      sig,
      len,
      COUNT(*) AS cnt
  FROM signatures
  GROUP BY sig, len
),

-- words that (a) start with 'r', (b) have ≥1 anagram (cnt>1), (c) length 4–5
eligible AS (
  SELECT
      s.word,
      sc.cnt - 1 AS anagram_count      -- exclude the word itself
  FROM signatures s
  JOIN sig_counts sc
        ON s.sig = sc.sig AND s.len = sc.len
  WHERE s.word LIKE 'r%'              -- starts with lowercase 'r'
    AND s.len BETWEEN 4 AND 5
    AND sc.cnt > 1
)

SELECT
    word,
    anagram_count
FROM eligible
ORDER BY word
LIMIT 10;