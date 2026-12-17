-- Dataset do Superset: UNICIDADE_PRE_NATAL
-- Banco: Esus (datalake_demo) | Linha de cuidado: Pré-Natal
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

/* UNICIDADE: CPF e CNS (Pré-Natal)
   Recorte:
   - cadastro ativo (st_ativo = 1)
   - cidadão com registro em tb_pre_natal (contado uma vez por pessoa)
   Normalização: remove caracteres não numéricos e descarta valores com
   todos os dígitos iguais (ex.: 00000000000).
   Duplicidade é medida dentro de cada município.
   Fórmula: Unicidade (%) = (avaliados - duplicados) / avaliados * 100 */

WITH cidadaos AS (

    SELECT DISTINCT
        'Campinorte' AS municipio,
        c.co_seq_cidadao,
        c.nu_cns::text AS nu_cns,
        c.nu_cpf::text AS nu_cpf
    FROM campinorte.tb_pre_natal pn
    INNER JOIN campinorte.tb_prontuario p
        ON pn.co_prontuario = p.co_seq_prontuario
    INNER JOIN campinorte.tb_cidadao c
        ON p.co_cidadao = c.co_seq_cidadao
    WHERE c.st_ativo = 1

    UNION ALL

    SELECT DISTINCT
        'Florestópolis',
        c.co_seq_cidadao,
        c.nu_cns::text,
        c.nu_cpf::text
    FROM florestopolis.tb_pre_natal pn
    INNER JOIN florestopolis.tb_prontuario p
        ON pn.co_prontuario = p.co_seq_prontuario
    INNER JOIN florestopolis.tb_cidadao c
        ON p.co_cidadao = c.co_seq_cidadao
    WHERE c.st_ativo = 1

    UNION ALL

    SELECT DISTINCT
        'Nilo Peçanha',
        c.co_seq_cidadao,
        c.nu_cns::text,
        c.nu_cpf::text
    FROM nilo_pecanha.tb_pre_natal pn
    INNER JOIN nilo_pecanha.tb_prontuario p
        ON pn.co_prontuario = p.co_seq_prontuario
    INNER JOIN nilo_pecanha.tb_cidadao c
        ON p.co_cidadao = c.co_seq_cidadao
    WHERE c.st_ativo = 1

    UNION ALL

    SELECT DISTINCT
        'São Salvador do Tocantins',
        c.co_seq_cidadao,
        c.nu_cns::text,
        c.nu_cpf::text
    FROM sao_salvador_to.tb_pre_natal pn
    INNER JOIN sao_salvador_to.tb_prontuario p
        ON pn.co_prontuario = p.co_seq_prontuario
    INNER JOIN sao_salvador_to.tb_cidadao c
        ON p.co_cidadao = c.co_seq_cidadao
    WHERE c.st_ativo = 1
),

/* ===== IDENTIFICADORES NORMALIZADOS ===== */
limpa AS (

    SELECT
        municipio,
        co_seq_cidadao,
        NULLIF(REGEXP_REPLACE(nu_cpf, '\D', '', 'g'), '') AS cpf_limpo,
        NULLIF(REGEXP_REPLACE(nu_cns, '\D', '', 'g'), '') AS cns_limpo
    FROM cidadaos
),

ids AS (

    SELECT
        municipio,
        co_seq_cidadao,
        CASE WHEN cpf_limpo ~ '^(\d)\1{10}$' THEN NULL ELSE cpf_limpo END AS cpf,
        CASE WHEN cns_limpo ~ '^(\d)\1{14}$' THEN NULL ELSE cns_limpo END AS cns
    FROM limpa
),

identificadores AS (

    SELECT municipio, co_seq_cidadao, 'CNS' AS campo, cns AS identificador
    FROM ids
    WHERE cns IS NOT NULL

    UNION ALL

    SELECT municipio, co_seq_cidadao, 'CPF', cpf
    FROM ids
    WHERE cpf IS NOT NULL
),

/* ===== QUANTAS VEZES CADA CPF/CNS APARECE NO MUNICÍPIO ===== */
dados AS (

    SELECT
        municipio,
        campo,
        COUNT(*) AS registros_avaliaveis,
        COUNT(*) FILTER (WHERE qtd > 1) AS registros_duplicados
    FROM (
        SELECT
            municipio,
            campo,
            co_seq_cidadao,
            identificador,
            COUNT(*) OVER (
                PARTITION BY municipio, campo, identificador
            ) AS qtd
        FROM identificadores
    ) x
    GROUP BY municipio, campo
),

municipios AS (
    SELECT 'Campinorte' AS municipio
    UNION ALL SELECT 'Nilo Peçanha'
    UNION ALL SELECT 'São Salvador do Tocantins'
    UNION ALL SELECT 'Florestópolis'
),

campos (campo, ordem) AS (
    VALUES ('CNS', 1), ('CPF', 2)
)

SELECT
    'Pré Natal' AS linha_cuidado,
    m.municipio,
    k.campo AS "Campo",
    COALESCE(d.registros_avaliaveis, 0) AS "Registros Avaliados",
    COALESCE(d.registros_duplicados, 0) AS "Registros Duplicados",
    COALESCE(
        ROUND(
            100.0 * (d.registros_avaliaveis - d.registros_duplicados)
            / NULLIF(d.registros_avaliaveis, 0), 2
        ), 0
    ) AS "Unicidade (%)"
FROM municipios m
CROSS JOIN campos k
LEFT JOIN dados d
    ON d.municipio = m.municipio
   AND d.campo = k.campo
ORDER BY m.municipio, k.ordem;
