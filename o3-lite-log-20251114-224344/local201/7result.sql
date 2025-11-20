WITH
-- 1. keep only 4-5 letter words that start with 'r'
filtered AS (
    SELECT words AS word
    FROM word_list
    WHERE length(words) BETWEEN 4 AND 5
      AND substr(words,1,1) = 'r'
),
-- 2. split every word into its characters (1 row per character)
chars(word, pos, ch) AS (
    SELECT word, 1 AS pos, substr(word,1,1) AS ch
    FROM filtered
    UNION ALL
    SELECT word,
           pos + 1,
           substr(word, pos + 1, 1)
    FROM chars
    WHERE pos + 1 <= length(word)
),
-- 3. list characters in sorted (alphabetical) order for each word
ordered_chars AS (
    SELECT word, ch
    FROM chars
    ORDER BY word, ch
),
-- 4. build a “signature” (sorted letters) for every word
signatures AS (
    SELECT word,
           group_concat(ch, '') AS sig
    FROM ordered_chars
    GROUP BY word
),
-- 5. keep only signatures that occur more than once (i.e., have anagrams)
sig_counts AS (
    SELECT sig, COUNT(*) AS anagram_count
    FROM signatures
    GROUP BY sig
    HAVING COUNT(*) > 1
),
-- 6. words (and their anagram counts) that satisfy all conditions
eligible AS (
    SELECT s.word, sc.anagram_count
    FROM signatures s
    JOIN sig_counts sc ON s.sig = sc.sig
)
-- 7. first 10 eligible words, alphabetically
SELECT word, anagram_count
FROM eligible
ORDER BY word
LIMIT 10;