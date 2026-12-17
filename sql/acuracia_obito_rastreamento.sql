-- Dataset do Superset: ACURACIA_OBITO_RASTREAMENTO_CANCER_COLO_UTERO
-- Banco: Esus (datalake_demo) | Linha de cuidado: Rastreamento do Câncer do Colo do Útero
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

-- Acurácia · Rastreamento do Câncer do Colo do Útero
-- Regra: Consultas após a data de óbito
-- (a regra Sexo x Identidade de gênero é avaliada no dataset ACURACIA_RASTREAMENTO_CANCER_COLO_UTERO)

WITH cidadaos AS (

    SELECT 'Campinorte' AS municipio,
           co_seq_cidadao,
           no_sexo::text AS no_sexo,
           tp_identidade_genero::text AS tp_identidade_genero,
           dt_nascimento, dt_obito, st_ativo
    FROM campinorte.tb_cidadao

    UNION ALL

    SELECT 'Nilo Peçanha',
           co_seq_cidadao,
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento, dt_obito, st_ativo
    FROM nilo_pecanha.tb_cidadao

    UNION ALL

    SELECT 'Florestópolis',
           co_seq_cidadao,
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento, dt_obito, st_ativo
    FROM florestopolis.tb_cidadao

    UNION ALL

    SELECT 'São Salvador do Tocantins',
           co_seq_cidadao,
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento, dt_obito, st_ativo
    FROM sao_salvador_to.tb_cidadao
),

-- Atendimentos ligados ao cidadão via prontuário
atendimentos AS (

    SELECT 'Campinorte' AS municipio,
           p.co_cidadao,
           a.dt_inicio
    FROM campinorte.tb_atend a
    JOIN campinorte.tb_prontuario p
      ON p.co_seq_prontuario = a.co_prontuario

    UNION ALL

    SELECT 'Nilo Peçanha',
           p.co_cidadao,
           a.dt_inicio
    FROM nilo_pecanha.tb_atend a
    JOIN nilo_pecanha.tb_prontuario p
      ON p.co_seq_prontuario = a.co_prontuario

    UNION ALL

    SELECT 'Florestópolis',
           p.co_cidadao,
           a.dt_inicio
    FROM florestopolis.tb_atend a
    JOIN florestopolis.tb_prontuario p
      ON p.co_seq_prontuario = a.co_prontuario

    UNION ALL

    SELECT 'São Salvador do Tocantins',
           p.co_cidadao,
           a.dt_inicio
    FROM sao_salvador_to.tb_atend a
    JOIN sao_salvador_to.tb_prontuario p
      ON p.co_seq_prontuario = a.co_prontuario
),

-- População alvo: ativos, 25 a 64 anos, com óbito registrado
--   * sexo feminino, exceto mulher trans
--   * sexo masculino com identidade homem trans
populacao_alvo AS (

    SELECT
        municipio,
        co_seq_cidadao,
        dt_obito
    FROM cidadaos
    WHERE st_ativo = 1
      AND ((no_sexo = 'FEMININO' AND (tp_identidade_genero <> 'MULHER_TRANS' OR tp_identidade_genero IS NULL))
           OR (no_sexo = 'MASCULINO' AND tp_identidade_genero = 'HOMEM_TRANS')
          )
      AND EXTRACT(YEAR FROM AGE(CURRENT_DATE, dt_nascimento)) > 24
      AND EXTRACT(YEAR FROM AGE(CURRENT_DATE, dt_nascimento)) < 65
      AND dt_obito IS NOT NULL
),

-- Unidade avaliada = cidadã da população alvo (mesma população usada em MEDIA_GERAL_ACURACIA_RASTREAMENTO).
-- Inconsistente = cidadã com algum atendimento posterior à data de óbito.
-- LEFT JOIN: cidadãs sem atendimento entram no total como corretas.
-- Município sem tabela de atendimentos (ex.: Nilo Peçanha) fica sem dados,
-- para não aparecer como 100% de acurácia.
consultas_obito AS (

    SELECT
        pa.municipio,
        COUNT(DISTINCT pa.co_seq_cidadao) AS total_registros,
        COUNT(DISTINCT pa.co_seq_cidadao) FILTER (
            WHERE a.dt_inicio::date > pa.dt_obito::date
        ) AS qtd_inconsistente
    FROM populacao_alvo pa
    LEFT JOIN atendimentos a
      ON a.municipio = pa.municipio
     AND a.co_cidadao = pa.co_seq_cidadao
    WHERE EXISTS (SELECT 1 FROM atendimentos x WHERE x.municipio = pa.municipio)
    GROUP BY pa.municipio
),

municipios AS (

    SELECT 'Campinorte' AS municipio
    UNION ALL SELECT 'Nilo Peçanha'
    UNION ALL SELECT 'São Salvador do Tocantins'
    UNION ALL SELECT 'Florestópolis'
)

SELECT
    'Rastreamento do Câncer do Colo do Útero' AS linha_cuidado,
    m.municipio                               AS municipio,
    'Consultas após data de óbito'            AS "Regra de Acurácia",
    COALESCE(o.qtd_inconsistente, 0)          AS "Registros Inconsistentes",
    COALESCE(o.total_registros, 0)            AS "Total de Registros",

    COALESCE(ROUND(100.0 * (o.total_registros - o.qtd_inconsistente)
                   / NULLIF(o.total_registros, 0), 2), 0) AS "Acurácia (%)",

    -- Regra única (1 recorte): vale 1. Município sem registros vale 0
    -- (não entra na média).
    CASE WHEN COALESCE(o.total_registros, 0) = 0
         THEN 0
         ELSE 1
    END AS "Peso"
FROM municipios m
LEFT JOIN consultas_obito o ON o.municipio = m.municipio
ORDER BY m.municipio
