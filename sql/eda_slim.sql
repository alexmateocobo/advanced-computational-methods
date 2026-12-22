-- EDA slim table: one row per patent publication, CPC codes kept as a plain string array.
-- Filter: patents only (no utility models), priority date 2010 or later,
-- at least one CPC code in sections G06, G10L, G16H, H04L, H04N, G05B.
CREATE SCHEMA IF NOT EXISTS `advanced-computational-methods.genai` OPTIONS (location = 'US');

CREATE OR REPLACE TABLE `advanced-computational-methods.genai.eda_slim` AS
SELECT
  p.publication_number,
  p.family_id,
  p.country_code,
  p.priority_date,
  ARRAY(SELECT c.code FROM UNNEST(p.cpc) c) AS cpc_codes
FROM `patents-public-data.patents.publications` AS p
WHERE p.application_kind != 'U'
  AND p.priority_date >= 20100101
  AND EXISTS (
    SELECT 1 FROM UNNEST(p.cpc) c
    WHERE REGEXP_CONTAINS(c.code, r'^(G06|G10L|G16H|H04L|H04N|G05B)')
  );
