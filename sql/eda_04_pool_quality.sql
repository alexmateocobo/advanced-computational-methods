-- EDA 4  Pool quality: for each Branch B class, how many families also carry G06N3/0475
-- A low share means the class is mostly non-GenAI and only valid combined with keywords (Q2).
-- G06N3/0475 exists from CPC 2023.01, so also report the share among families with priority year >= 2023.
WITH pool AS (
  SELECT * FROM UNNEST([
    STRUCT('G06F18/214' AS class_label, r'^G06F18/214' AS re),
    STRUCT('G06F40/2',  r'^G06F40/2'),
    STRUCT('G06F40/4',  r'^G06F40/4'),
    STRUCT('G06F40/5',  r'^G06F40/5'),
    STRUCT('G06N3/02-09', r'^G06N3/0[2-9]'),
    STRUCT('G06N3/10',  r'^G06N3/10'),
    STRUCT('G06N20',    r'^G06N20/'),
    STRUCT('G06Q10/04', r'^G06Q10/04'),
    STRUCT('G06T2207/20', r'^G06T2207/20'),
    STRUCT('G06V10/7',  r'^G06V10/7'),
    STRUCT('G06V10/8',  r'^G06V10/8'),
    STRUCT('G10L13',    r'^G10L13/'),
    STRUCT('G16H30/40', r'^G16H30/40'),
    STRUCT('H04L51/02', r'^H04L51/02')
  ])
),
fam AS (
  SELECT
    IF(IFNULL(family_id, '-1') IN ('-1', ''), CONCAT('pub:', publication_number), family_id) AS fam_key,
    DIV(MIN(priority_date), 10000) AS prio_year,
    ARRAY_CONCAT_AGG(cpc_codes) AS all_codes
  FROM `advanced-computational-methods.genai.eda_slim`
  GROUP BY fam_key
),
flags AS (
  SELECT
    f.fam_key, f.prio_year, p.class_label,
    EXISTS (SELECT 1 FROM UNNEST(f.all_codes) c WHERE REGEXP_CONTAINS(c, p.re)) AS in_class,
    'G06N3/0475' IN UNNEST(f.all_codes) AS has_core
  FROM fam AS f CROSS JOIN pool AS p
)
SELECT
  class_label,
  COUNTIF(in_class)                                              AS n_families,
  COUNTIF(in_class AND has_core)                                 AS n_with_core,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(in_class AND has_core), COUNTIF(in_class)), 3) AS pct_with_core,
  COUNTIF(in_class AND prio_year >= 2023)                        AS n_families_2023plus,
  COUNTIF(in_class AND has_core AND prio_year >= 2023)           AS n_with_core_2023plus,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(in_class AND has_core AND prio_year >= 2023),
                          COUNTIF(in_class AND prio_year >= 2023)), 3) AS pct_with_core_2023plus
FROM flags
GROUP BY class_label
ORDER BY n_families DESC;
