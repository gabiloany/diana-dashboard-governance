-- Dataset do Superset: MEDIA_GERAL_ACURACIA_RASTREAMENTO
-- Banco: Esus (datalake_demo) | Linha de cuidado: Rastreamento do Câncer do Colo do Útero
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

-- Acurácia Geral · Big Number · Rastreamento do Câncer do Colo do Útero
-- Média simples das acurácias de cada regra, por município.
-- Regras: (1) Sexo x Identidade de gênero  (2) Consultas após data de óbito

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

municipios AS (

    SELECT 'Campinorte' AS municipio
    UNION ALL SELECT 'Nilo Peçanha'
    UNION ALL SELECT 'São Salvador do Tocantins'
    UNION ALL SELECT 'Florestópolis'
),

atendimentos AS (

    SELECT 'Campinorte' AS municipio,
           p.co_cidadao,
           a.dt_inicio
    FROM campinorte.tb_atend a
    JOIN campinorte.tb_prontuario p
      ON p.co_seq_prontuario = a.co_prontuario

    UNION ALL

    SELECT 'Nilo Peçanha' AS municipio,
           p.co_cidadao,
           a.dt_inicio
    FROM nilo_pecanha.tb_atend a
    JOIN nilo_pecanha.tb_prontuario p
      ON p.co_seq_prontuario = a.co_prontuario

    UNION ALL

    SELECT 'Florestópolis' AS municipio,
           p.co_cidadao,
           a.dt_inicio
    FROM florestopolis.tb_atend a
    JOIN florestopolis.tb_prontuario p
      ON p.co_seq_prontuario = a.co_prontuario

    UNION ALL

    SELECT 'São Salvador do Tocantins' AS municipio,
           p.co_cidadao,
           a.dt_inicio
    FROM sao_salvador_to.tb_atend a
    JOIN sao_salvador_to.tb_prontuario p
      ON p.co_seq_prontuario = a.co_prontuario
),

-- Regra 1: Sexo x Identidade de gênero
populacao AS (

    SELECT
        municipio,
        UPPER(TRIM(no_sexo))              AS sexo,
        UPPER(TRIM(tp_identidade_genero)) AS identidade
    FROM cidadaos
    WHERE st_ativo = 1
      AND dt_nascimento IS NOT NULL
      AND EXTRACT(YEAR FROM AGE(CURRENT_DATE, dt_nascimento)) BETWEEN 25 AND 64
),

regras (sexo, identidade) AS (
    VALUES
        ('FEMININO',  'HOMEM_CIS'),
        ('FEMININO',  'MULHER_TRANS'),
        ('MASCULINO', 'HOMEM_TRANS'),
        ('MASCULINO', 'MULHER_CIS')
),

totais_sexo AS (

    SELECT
        p.municipio,
        COUNT(*) AS total_registros,
        COUNT(*) FILTER (
            WHERE EXISTS (
                SELECT 1
                FROM regras r
                WHERE r.sexo = p.sexo
                  AND r.identidade = p.identidade
            )
        ) AS qtd_inconsistente
    FROM populacao p
    GROUP BY p.municipio
),

-- Regra 2: Consultas após data de óbito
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

-- Unificação: uma linha por município x regra
base_rastreamento AS (

    SELECT m.municipio,
           'Sexo x Identidade de gênero'    AS regra_acuracia,
           COALESCE(t.total_registros, 0)   AS total_registros,
           COALESCE(t.qtd_inconsistente, 0) AS qtd_inconsistente
    FROM municipios m
    LEFT JOIN totais_sexo t
      ON t.municipio = m.municipio

    UNION ALL

    SELECT m.municipio,
           'Consultas após data de óbito',
           COALESCE(o.total_registros, 0),
           COALESCE(o.qtd_inconsistente, 0)
    FROM municipios m
    LEFT JOIN consultas_obito o
      ON o.municipio = m.municipio
),

por_regra_rastreamento AS (

    SELECT
        municipio,
        regra_acuracia,
        100.0 * (SUM(total_registros) - SUM(qtd_inconsistente))
              / NULLIF(SUM(total_registros), 0) AS acuracia
    FROM base_rastreamento
    GROUP BY municipio, regra_acuracia
)

-- RESULTADO · média simples das regras, por município
SELECT
    'Rastreamento do Câncer do Colo do Útero' AS linha_cuidado,
    municipio,
    ROUND(AVG(acuracia) / 100, 4)             AS "Acurácia Geral (%)"
FROM por_regra_rastreamento
GROUP BY municipio
ORDER BY municipio;
