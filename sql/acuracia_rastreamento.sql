-- Dataset do Superset: ACURACIA_RASTREAMENTO_CANCER_COLO_UTERO
-- Banco: Esus (datalake_demo) | Linha de cuidado: Rastreamento do Câncer do Colo do Útero
-- Arquivo extraído do dashboard_diana.zip. Cole em Datasets > (dataset) > Edit > SQL.

WITH cidadaos AS (

    SELECT 'Campinorte' AS municipio,
           no_sexo::text AS no_sexo,
           tp_identidade_genero::text AS tp_identidade_genero,
           dt_nascimento, st_ativo
    FROM campinorte.tb_cidadao

    UNION ALL

    SELECT 'Nilo Peçanha',
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento, st_ativo
    FROM nilo_pecanha.tb_cidadao

    UNION ALL

    SELECT 'Florestópolis',
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento, st_ativo
    FROM florestopolis.tb_cidadao

    UNION ALL

    SELECT 'São Salvador do Tocantins',
           no_sexo::text,
           tp_identidade_genero::text,
           dt_nascimento, st_ativo
    FROM sao_salvador_to.tb_cidadao
),

-- Recorte: cadastros ativos, 25 a 64 anos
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

-- Combinações consideradas inconsistentes
regras (sexo, identidade, recorte, ordem) AS (
    VALUES
        ('FEMININO',  'HOMEM_CIS',    'Feminino e Homem Cis',    1),
        ('FEMININO',  'MULHER_TRANS', 'Feminino e Mulher Trans', 2),
        ('MASCULINO', 'HOMEM_TRANS',  'Masculino e Homem Trans', 3),
        ('MASCULINO', 'MULHER_CIS',   'Masculino e Mulher Cis',  4)
),

contagem AS (

    SELECT p.municipio, r.recorte, COUNT(*) AS qtd
    FROM populacao p
    JOIN regras r
      ON r.sexo = p.sexo
     AND r.identidade = p.identidade
    GROUP BY p.municipio, r.recorte
),

totais AS (

    SELECT
        p.municipio,
        COUNT(*) AS total_registros,
        COUNT(*) FILTER (
            WHERE EXISTS (
                SELECT 1 FROM regras r
                WHERE r.sexo = p.sexo AND r.identidade = p.identidade
            )
        ) AS qtd_inconsistente
    FROM populacao p
    GROUP BY p.municipio
),

municipios AS (

    SELECT 'Campinorte' AS municipio
    UNION ALL SELECT 'Nilo Peçanha'
    UNION ALL SELECT 'São Salvador do Tocantins'
    UNION ALL SELECT 'Florestópolis'
),

-- Regra 1: sexo x identidade de gênero
-- (regras de acurácia adicionais entram como novo bloco com UNION ALL, mesmas colunas)
acuracia_sexo_identidade AS (

    SELECT
        m.municipio,
        'Sexo x Identidade de gênero' AS regra_acuracia,
        r.recorte,
        r.ordem,
        COALESCE(c.qtd, 0)            AS qtd_inconsistente_recorte,
        t.total_registros,
        t.qtd_inconsistente           AS qtd_inconsistente_regra
    FROM municipios m
    CROSS JOIN regras r
    LEFT JOIN contagem c ON c.municipio = m.municipio AND c.recorte = r.recorte
    LEFT JOIN totais   t ON t.municipio = m.municipio
),

final AS (

    SELECT * FROM acuracia_sexo_identidade
    -- UNION ALL SELECT ... (próxima regra)
),

numerado AS (

    SELECT f.*,
           COUNT(*) OVER (PARTITION BY f.municipio, f.regra_acuracia) AS qtd_recortes
    FROM final f
)

SELECT
    'Rastreamento do Câncer do Colo do Útero' AS linha_cuidado,
    municipio                                 AS municipio,
    regra_acuracia                            AS "Regra de Acurácia",
    recorte                                   AS "Sexo + Identidade de Gênero",
    qtd_inconsistente_recorte                 AS "Registros Inconsistentes",
    COALESCE(total_registros, 0)              AS "Total de Registros",

    COALESCE(ROUND(100.0 * (total_registros - qtd_inconsistente_regra)
                   / NULLIF(total_registros, 0), 2), 0) AS "Acurácia (%)",

    -- Cada regra vale 1 no total, dividido entre os seus recortes.
    -- Município sem registros vale 0 (não entra na média).
    CASE WHEN COALESCE(total_registros, 0) = 0
         THEN 0
         ELSE 1.0 / qtd_recortes
    END AS "Peso"
FROM numerado
ORDER BY municipio, regra_acuracia, ordem;
