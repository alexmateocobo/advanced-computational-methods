-- EDA 1  CPC landscape: distinct families per CPC subclass, main group and full symbol
-- Reads only genai.eda_slim. Family key as in Q3 (own family if family_id is -1 or empty).
-- Full symbols with fewer than 5 families are dropped to keep the export small.
WITH codes AS (
  SELECT
    IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
    publication_number,
    code
  FROM `advanced-computational-methods.genai.eda_slim`, UNNEST(cpc_codes) AS code
),
lv AS (
  SELECT fam_key, publication_number, 'subclass' AS level, SUBSTR(code, 1, 4) AS cpc FROM codes
  UNION ALL
  SELECT fam_key, publication_number, 'main_group', REGEXP_EXTRACT(code, r'^([A-Z]\d{2}[A-Z]\d+)/') FROM codes
  UNION ALL
  SELECT fam_key, publication_number, 'symbol', code FROM codes
)
SELECT
  level,
  cpc,
  COUNT(DISTINCT fam_key)           AS n_families,
  COUNT(DISTINCT publication_number) AS n_publications
FROM lv
WHERE cpc IS NOT NULL
GROUP BY level, cpc
HAVING level != 'symbol' OR n_families >= 5
ORDER BY level, n_families DESC;
