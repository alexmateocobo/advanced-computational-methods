-- Region support: (1) country -> region lookup, (2) geo slim table with applicant and inventor countries.
-- Built from genai.eda_slim (same filter) joined to patents.publications for the country columns only.
-- Empty-string country codes (missing in the source) are dropped.
-- Regions: US, CN, JP, KR, TW, UK, EU27; EP -> EPO and WO -> PCT (origin unresolved: first filing at the EPO or as a PCT application);
-- every other country is 'Other' (assigned in the queries). The applicant/inventor country columns are sparse after 2013
-- (none for CN and JP publications), so the region analysis uses origin_office from sql/eda_origin.sql instead.
CREATE OR REPLACE TABLE `advanced-computational-methods.genai.region_map` AS
SELECT * FROM UNNEST([
  STRUCT('US' AS country_code, 'US' AS region), ('CN', 'CN'), ('JP', 'JP'), ('KR', 'KR'), ('TW', 'TW'), ('GB', 'UK'), ('EP', 'EPO'), ('WO', 'PCT'),
  ('AT', 'EU27'), ('BE', 'EU27'), ('BG', 'EU27'), ('HR', 'EU27'), ('CY', 'EU27'), ('CZ', 'EU27'), ('DK', 'EU27'),
  ('EE', 'EU27'), ('FI', 'EU27'), ('FR', 'EU27'), ('DE', 'EU27'), ('GR', 'EU27'), ('HU', 'EU27'), ('IE', 'EU27'),
  ('IT', 'EU27'), ('LV', 'EU27'), ('LT', 'EU27'), ('LU', 'EU27'), ('MT', 'EU27'), ('NL', 'EU27'), ('PL', 'EU27'),
  ('PT', 'EU27'), ('RO', 'EU27'), ('SK', 'EU27'), ('SI', 'EU27'), ('ES', 'EU27'), ('SE', 'EU27')
]);

CREATE OR REPLACE TABLE `advanced-computational-methods.genai.eda_slim_geo` AS
SELECT
  s.publication_number,
  s.family_id,
  s.priority_date,
  s.country_code AS office,                                   -- publishing office (US, CN, EP, WO, ...)
  ARRAY(SELECT DISTINCT a.country_code FROM UNNEST(p.assignee_harmonized) a WHERE a.country_code IS NOT NULL AND a.country_code != '') AS applicant_countries,
  ARRAY(SELECT DISTINCT i.country_code FROM UNNEST(p.inventor_harmonized) i WHERE i.country_code IS NOT NULL AND i.country_code != '') AS inventor_countries,
  ARRAY(SELECT DISTINCT SUBSTR(c, 1, 4) FROM UNNEST(s.cpc_codes) c) AS subclasses,
  EXISTS (SELECT 1 FROM UNNEST(s.cpc_codes) c WHERE STARTS_WITH(c, 'G06N')) AS has_g06n,
  'G06N3/0475' IN UNNEST(s.cpc_codes) AS has_core,
  EXISTS (
    SELECT 1 FROM UNNEST(s.cpc_codes) c
    WHERE REGEXP_CONTAINS(c,
      r'^(G06F18/214|G06F40/2|G06F40/[45]|G06N3/(0[2-9]|10)|G06N20/|G06Q10/04|G06T2207/20|G06V10/[78]|G10L13/|G16H30/40|H04L51/02)')
  ) AS in_pool
FROM `advanced-computational-methods.genai.eda_slim` AS s
JOIN `patents-public-data.patents.publications` AS p USING (publication_number);
