-- Dataset do Superset: ACURACIA_PRE_NATAL
-- Banco: Esus (datalake_demo) | Linha de cuidado: Pré-Natal
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

WITH base AS (
 
    SELECT
        'Campinorte'::TEXT AS municipio,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 1)::INTEGER
        END AS sistolica,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 2)::INTEGER
        END AS diastolica
    FROM campinorte.tb_medicao m
    JOIN campinorte.tb_atend_prof ap
        ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE m.nu_medicao_pressao_arterial IS NOT NULL
      AND ap.tp_atend_prof = 8
 
    UNION ALL
 
    SELECT
        'Florestópolis'::TEXT AS municipio,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 1)::INTEGER
        END AS sistolica,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 2)::INTEGER
        END AS diastolica
    FROM florestopolis.tb_medicao m
    JOIN florestopolis.tb_atend_prof ap
        ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE m.nu_medicao_pressao_arterial IS NOT NULL
      AND ap.tp_atend_prof = 8
 
    UNION ALL
 
    SELECT
        'Nilo Peçanha'::TEXT AS municipio,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 1)::INTEGER
        END AS sistolica,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 2)::INTEGER
        END AS diastolica
    FROM nilo_pecanha.tb_medicao m
    JOIN nilo_pecanha.tb_atend_prof ap
        ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE m.nu_medicao_pressao_arterial IS NOT NULL
      AND ap.tp_atend_prof = 8
 
    UNION ALL
 
    SELECT
        'São Salvador do Tocantins'::TEXT AS municipio,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 1)::INTEGER
        END AS sistolica,
        CASE
            WHEN m.nu_medicao_pressao_arterial ~ '^\d+/\d+$'
            THEN SPLIT_PART(m.nu_medicao_pressao_arterial, '/', 2)::INTEGER
        END AS diastolica
    FROM sao_salvador_to.tb_medicao m
    JOIN sao_salvador_to.tb_atend_prof ap
        ON m.co_atend_prof = ap.co_seq_atend_prof
    WHERE m.nu_medicao_pressao_arterial IS NOT NULL
      AND ap.tp_atend_prof = 8
),
 
municipios AS (
 
    SELECT 'Campinorte'::TEXT AS municipio
    UNION ALL SELECT 'Nilo Peçanha'::TEXT
    UNION ALL SELECT 'São Salvador do Tocantins'::TEXT
    UNION ALL SELECT 'Florestópolis'::TEXT
),
 
recortes (recorte, ordem) AS (
    VALUES
        ('Pressão sistólica > 250'::TEXT, 1),
        ('Pressão diastólica > 250'::TEXT, 2),
        ('Sistólica <= diastólica'::TEXT, 3)
),
 
resumo AS (
 
    SELECT
        municipio,
        'Pressão sistólica > 250'::TEXT AS recorte,
        COUNT(*) AS total_registros,
        COUNT(*) FILTER (
            WHERE sistolica > 250
               OR sistolica IS NULL
        ) AS qtd_inconsistente
    FROM base
    GROUP BY municipio
 
    UNION ALL
 
    SELECT
        municipio,
        'Pressão diastólica > 250'::TEXT AS recorte,
        COUNT(*) AS total_registros,
        COUNT(*) FILTER (
            WHERE diastolica > 250
               OR diastolica IS NULL
        ) AS qtd_inconsistente
    FROM base
    GROUP BY municipio
 
    UNION ALL
 
    SELECT
        municipio,
        'Sistólica <= diastólica'::TEXT AS recorte,
        COUNT(*) AS total_registros,
        COUNT(*) FILTER (
            WHERE sistolica <= diastolica
        ) AS qtd_inconsistente
    FROM base
    GROUP BY municipio
),
 
geral AS (
 
    SELECT
        municipio,
        ROUND(
            100.0 * COUNT(*) FILTER (
                WHERE NOT inconsistente
            ) / NULLIF(COUNT(*), 0),
            2
        ) AS acuracia_geral
    FROM (
        SELECT
            municipio,
            COALESCE(
                sistolica > 250
                OR sistolica IS NULL
                OR diastolica > 250
                OR diastolica IS NULL
                OR sistolica <= diastolica,
                TRUE
            ) AS inconsistente
        FROM base
    ) f
    GROUP BY municipio
)
 
SELECT
    'Pré Natal' AS linha_cuidado,
    m.municipio,
    rc.recorte AS "Pressão Arterial",
    COALESCE(r.total_registros, 0) AS "Total de Registros",
    COALESCE(r.qtd_inconsistente, 0) AS "Registros Inconsistentes",
    COALESCE(g.acuracia_geral, 0) AS "Acurácia Geral (%)"
FROM municipios m
CROSS JOIN recortes rc
LEFT JOIN resumo r ON r.municipio = m.municipio AND r.recorte = rc.recorte
LEFT JOIN geral g ON g.municipio = m.municipio ORDER BY m.municipio, rc.ordem;
