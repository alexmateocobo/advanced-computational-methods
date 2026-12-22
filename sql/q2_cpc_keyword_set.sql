-- Q2  CPC plus keyword GenAI set (WIPO GenAI PLR 2024, "Generative AI total", Branches A to D)
-- Text = English title + abstract (WIPO also searched claims; see the cost note).
CREATE OR REPLACE TABLE `advanced-computational-methods.genai.q2_genai_set` AS
WITH pubs AS (
  SELECT
    p.publication_number,
    p.family_id,
    p.country_code,
    p.priority_date,
    p.publication_date,
    p.assignee_harmonized,
    CONCAT(
      IFNULL((SELECT STRING_AGG(t.text, ' ') FROM UNNEST(p.title_localized) t WHERE t.language = 'en'), ''), ' ',
      IFNULL((SELECT STRING_AGG(a.text, ' ') FROM UNNEST(p.abstract_localized) a WHERE a.language = 'en'), '')
    ) AS ta_raw,
    EXISTS (SELECT 1 FROM UNNEST(p.cpc) c WHERE c.code = 'G06N3/0475') AS cpc_core,
    EXISTS (
      SELECT 1 FROM UNNEST(p.cpc) c
      WHERE REGEXP_CONTAINS(c.code,
        r'^(G06F18/214|G06F40/2|G06F40/[45]|G06N3/(0[2-9]|10)|G06N20/|G06Q10/04|G06T2207/20|G06V10/[78]|G10L13/|G16H30/40|H04L51/02)')
    ) AS cpc_pool
  FROM `patents-public-data.patents.publications` AS p
  WHERE p.application_kind != 'U'
),
txt AS (
  SELECT *, LOWER(ta_raw) AS ta FROM pubs
),
flagged AS (
  SELECT
    publication_number, family_id, country_code, priority_date, publication_date, assignee_harmonized,
    -- Branch A: GenAI phrases on their own
    REGEXP_CONTAINS(ta,
      r'generative\w*\W+(?:\w+\W+){0,3}(?:ai\b|artificial\W+intel|adversarial)|\b(?:ai|artificial\W+intelligence|adversarial)\W+(?:\w+\W+){0,3}generative|generative\W+pre\W?trained\W+(?:\w+\W+){0,3}(?:language\W+model|transformer)|chat\W?gpt|variational\W+auto\W?encoder|generative\W+adversarial\W+network|diffusion\W+probabilistic\W+model|auto\W?regressiv\w*\W+model'
    ) AS branch_a,
    -- Branch B: classification pool AND (Branch A phrases OR short forms)
    cpc_pool AND (
      REGEXP_CONTAINS(ta,
        r'generative\w*\W+(?:\w+\W+){0,3}(?:ai\b|artificial\W+intel|adversarial)|generative\W+pre\W?trained|chat\W?gpt|\bgenai\b|\bvaes?\b|\bgpt\W?[34]|variational\W+(?:\w+\W+){0,3}auto\W?encoder|generative\W+adversarial\W+network|diffusion\W+probabilistic\W+model|diffusional\W+network|generative\W+latent\W+optimi[sz]ation|neural\W+radiance\W+field|auto\W?regressiv\w*\W+(?:\w+\W+){0,3}model|(?:denoising|video|models|stable)\W+(?:\w+\W+){0,3}diffusion\w*\W+model')
      OR REGEXP_CONTAINS(ta_raw, r'\bGANs?\b')      -- case sensitive: avoids GaN (gallium nitride)
    ) AS branch_b,
    -- Branch C: (modality NEAR5 generat*) AND architecture term
    REGEXP_CONTAINS(ta,
      r'\b(?:image|text|video|speech|3d\W+model|gene\W+sequenc|design|(?:program|computer|software)\w*\W+code|music|scene|molecul|synthetic\W+data|word\W+sequenc)\w*\W+(?:\w+\W+){0,5}generat|\bgenerat\w*\W+(?:\w+\W+){0,5}(?:image|text|video|speech|3d\W+model|gene\W+sequenc|design|(?:program|computer|software)\w*\W+code|music|scene|molecul|synthetic\W+data|word\W+sequenc)|generative\w*\W+(?:\w+\W+){0,3}model')
    AND (
      REGEXP_CONTAINS(ta,
        r'transformer|auto\W?encoder|\bllms?\b|large\W+language\W+model|generat\w*\W+adversarial\W+network|auto\W?regressiv\w*\W+model|diffusion\W+probabilistic\W+model')
      OR REGEXP_CONTAINS(ta_raw, r'\bGANs?\b')
    ) AS branch_c,
    -- Branch D: G06N3/0475 on its own
    cpc_core AS branch_d
  FROM txt
)
SELECT *
FROM flagged
WHERE branch_a OR branch_b OR branch_c OR branch_d;
