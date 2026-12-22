-- EDA 2  Trend: distinct families per CPC code per priority year (2010 to 2025)
-- Levels: every subclass; main groups with at least 10 families in the year;
-- full symbols of the WIPO Branch B pool and G06N3/0475 (the study set).
-- Family priority year = earliest priority date of its members.
WITH fam AS (
  SELECT
    IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
    DIV(MIN(priority_date), 10000) AS prio_year,
    ARRAY_CONCAT_AGG(cpc_codes) AS all_codes
  FROM `advanced-computational-methods.genai.eda_slim`
  GROUP BY fam_key
),
codes AS (
  SELECT DISTINCT fam_key, prio_year, code
  FROM fam, UNNEST(all_codes) AS code
  WHERE prio_year BETWEEN 2010 AND 2025
),
lv AS (
  SELECT fam_key, prio_year, 'subclass' AS level, SUBSTR(code, 1, 4) AS cpc FROM codes
  UNION ALL
  SELECT fam_key, prio_year, 'main_group', REGEXP_EXTRACT(code, r'^([A-Z]\d{2}[A-Z]\d+)/') FROM codes
  UNION ALL
  SELECT fam_key, prio_year, 'study_symbol', code FROM codes
  WHERE code = 'G06N3/0475'
     OR REGEXP_CONTAINS(code,
       r'^(G06F18/214|G06F40/2|G06F40/[45]|G06N3/(0[2-9]|10)|G06N20/|G06Q10/04|G06T2207/20|G06V10/[78]|G10L13/|G16H30/40|H04L51/02)')
)
SELECT level, cpc, prio_year, COUNT(DISTINCT fam_key) AS n_families
FROM lv
WHERE cpc IS NOT NULL
GROUP BY level, cpc, prio_year
HAVING level != 'main_group' OR n_families >= 10
ORDER BY level, cpc, prio_year;
