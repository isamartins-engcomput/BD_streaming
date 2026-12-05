-- Integrantes: Isadora Martins, Pedro Sperandio, Vitor Amâncio, Pablo Santos
-- ============================================================================
-- TRABALHO 2 DE BANCO DE DADOS 1
-- Plataforma de Streaming de Filmes e Séries
-- ============================================================================

SET client_encoding = 'UTF8';
SET client_min_messages = WARNING;

BEGIN;

-- ============================================================================
-- 1. DDL
-- ============================================================================

DROP TABLE IF EXISTS historico_reproducao CASCADE;
DROP TABLE IF EXISTS conteudo_artista CASCADE;
DROP TABLE IF EXISTS artista CASCADE;
DROP TABLE IF EXISTS conteudo_genero CASCADE;
DROP TABLE IF EXISTS genero CASCADE;
DROP TABLE IF EXISTS serie CASCADE;
DROP TABLE IF EXISTS filme CASCADE;
DROP TABLE IF EXISTS conteudo CASCADE;
DROP TABLE IF EXISTS pagamento_pix CASCADE;
DROP TABLE IF EXISTS pagamento_cartao CASCADE;
DROP TABLE IF EXISTS pagamento CASCADE;
DROP TABLE IF EXISTS perfil CASCADE;
DROP TABLE IF EXISTS usuario CASCADE;
DROP TABLE IF EXISTS plano CASCADE;

-- ----------------------------------------------------------------------------
-- CONTAS
-- ----------------------------------------------------------------------------

CREATE TABLE plano (
    id_plano          SERIAL       PRIMARY KEY,
    nome              VARCHAR(60)  NOT NULL UNIQUE,
    valor_mensal      NUMERIC(8,2) NOT NULL CHECK (valor_mensal > 0),
    qualidade_maxima  VARCHAR(10)  NOT NULL CHECK (qualidade_maxima IN ('720p', '1080p', '4K')),
    limite_telas      SMALLINT     NOT NULL CHECK (limite_telas > 0)
);

CREATE TABLE usuario (
    id_usuario     SERIAL       PRIMARY KEY,
    id_plano       INT          NOT NULL,
    nome           VARCHAR(100) NOT NULL,
    email          VARCHAR(120) NOT NULL UNIQUE,
    data_cadastro  DATE         NOT NULL,
    pais           VARCHAR(50)  NOT NULL,
    CONSTRAINT fk_usuario_plano FOREIGN KEY (id_plano)
        REFERENCES plano (id_plano)
);

CREATE TABLE perfil (
    id_perfil             SERIAL      PRIMARY KEY,
    id_usuario            INT         NOT NULL,
    nome_perfil           VARCHAR(50) NOT NULL,
    infantil              BOOLEAN     NOT NULL DEFAULT FALSE,
    classificacao_maxima  SMALLINT    NOT NULL CHECK (classificacao_maxima IN (0, 10, 12, 14, 16, 18)),
    CONSTRAINT fk_perfil_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuario (id_usuario)
);

-- ----------------------------------------------------------------------------
-- FINANCEIRO
-- ----------------------------------------------------------------------------

CREATE TABLE pagamento (
    id_pagamento    SERIAL       PRIMARY KEY,
    id_usuario      INT          NOT NULL,
    valor           NUMERIC(8,2) NOT NULL CHECK (valor > 0),
    data_pagamento  TIMESTAMP    NOT NULL,
    status          VARCHAR(20)  NOT NULL CHECK (status IN ('APROVADO', 'PENDENTE', 'CANCELADO', 'ESTORNADO')),
    CONSTRAINT fk_pagamento_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuario (id_usuario)
);

CREATE TABLE pagamento_cartao (
    id_pagamento      INT         PRIMARY KEY,
    bandeira          VARCHAR(20) NOT NULL,
    ultimos_4_digitos CHAR(4)     NOT NULL CHECK (ultimos_4_digitos ~ '^[0-9]{4}$'),
    parcelas          SMALLINT    NOT NULL CHECK (parcelas >= 1),
    CONSTRAINT fk_pagamento_cartao_pagamento FOREIGN KEY (id_pagamento)
        REFERENCES pagamento (id_pagamento)
        ON DELETE CASCADE
);

CREATE TABLE pagamento_pix (
    id_pagamento      INT          PRIMARY KEY,
    chave_pix         VARCHAR(100) NOT NULL,
    codigo_transacao  VARCHAR(64)  NOT NULL UNIQUE,
    CONSTRAINT fk_pagamento_pix_pagamento FOREIGN KEY (id_pagamento)
        REFERENCES pagamento (id_pagamento)
        ON DELETE CASCADE
);

-- ----------------------------------------------------------------------------
-- CATÁLOGO
-- ----------------------------------------------------------------------------

CREATE TABLE conteudo (
    id_conteudo               SERIAL       PRIMARY KEY,
    titulo                    VARCHAR(150) NOT NULL,
    ano_lancamento            SMALLINT     NOT NULL CHECK (ano_lancamento >= 1900),
    classificacao_indicativa  SMALLINT     NOT NULL CHECK (classificacao_indicativa IN (0, 10, 12, 14, 16, 18)),
    idioma_original           VARCHAR(30)  NOT NULL,
    sinopse                   TEXT         NOT NULL
);

CREATE TABLE filme (
    id_conteudo       INT          PRIMARY KEY,
    duracao_minutos   SMALLINT     NOT NULL CHECK (duracao_minutos > 0),
    orcamento         NUMERIC(12,2) NOT NULL CHECK (orcamento >= 0),
    CONSTRAINT fk_filme_conteudo FOREIGN KEY (id_conteudo)
        REFERENCES conteudo (id_conteudo)
        ON DELETE CASCADE
);

CREATE TABLE serie (
    id_conteudo       INT         PRIMARY KEY,
    qtd_temporadas    SMALLINT    NOT NULL CHECK (qtd_temporadas >= 1),
    em_andamento      BOOLEAN     NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_serie_conteudo FOREIGN KEY (id_conteudo)
        REFERENCES conteudo (id_conteudo)
        ON DELETE CASCADE
);

CREATE TABLE genero (
    id_genero  SERIAL       PRIMARY KEY,
    nome       VARCHAR(40)  NOT NULL UNIQUE,
    descricao  VARCHAR(200) NOT NULL
);

CREATE TABLE conteudo_genero (
    id_conteudo  INT NOT NULL,
    id_genero    INT NOT NULL,
    PRIMARY KEY (id_conteudo, id_genero),
    CONSTRAINT fk_conteudo_genero_conteudo FOREIGN KEY (id_conteudo)
        REFERENCES conteudo (id_conteudo)
        ON DELETE CASCADE,
    CONSTRAINT fk_conteudo_genero_genero FOREIGN KEY (id_genero)
        REFERENCES genero (id_genero)
        ON DELETE CASCADE
);

CREATE TABLE artista (
    id_artista       SERIAL       PRIMARY KEY,
    nome             VARCHAR(100) NOT NULL,
    nacionalidade    VARCHAR(50)  NOT NULL,
    data_nascimento  DATE         NOT NULL
);

CREATE TABLE conteudo_artista (
    id_conteudo  INT         NOT NULL,
    id_artista   INT         NOT NULL,
    funcao       VARCHAR(30) NOT NULL,
    personagem   VARCHAR(80),
    PRIMARY KEY (id_conteudo, id_artista, funcao),
    CONSTRAINT fk_conteudo_artista_conteudo FOREIGN KEY (id_conteudo)
        REFERENCES conteudo (id_conteudo)
        ON DELETE CASCADE,
    CONSTRAINT fk_conteudo_artista_artista FOREIGN KEY (id_artista)
        REFERENCES artista (id_artista)
        ON DELETE CASCADE
);

-- ----------------------------------------------------------------------------
-- CONSUMO
-- ----------------------------------------------------------------------------

CREATE TABLE historico_reproducao (
    id_historico           SERIAL       PRIMARY KEY,
    id_perfil              INT          NOT NULL,
    id_conteudo            INT          NOT NULL,
    data_hora_inicio       TIMESTAMP    NOT NULL,
    tempo_assistido_min    SMALLINT     NOT NULL CHECK (tempo_assistido_min >= 0),
    concluido              BOOLEAN      NOT NULL DEFAULT FALSE,
    dispositivo            VARCHAR(30)  NOT NULL,
    CONSTRAINT fk_historico_perfil FOREIGN KEY (id_perfil)
        REFERENCES perfil (id_perfil)
        ON DELETE CASCADE,
    CONSTRAINT fk_historico_conteudo FOREIGN KEY (id_conteudo)
        REFERENCES conteudo (id_conteudo)
        ON DELETE CASCADE
);

CREATE INDEX idx_usuario_plano          ON usuario (id_plano);
CREATE INDEX idx_perfil_usuario         ON perfil (id_usuario);
CREATE INDEX idx_pagamento_usuario      ON pagamento (id_usuario);
CREATE INDEX idx_pagamento_data         ON pagamento (data_pagamento);
CREATE INDEX idx_conteudo_genero_genero ON conteudo_genero (id_genero);
CREATE INDEX idx_conteudo_artista_art   ON conteudo_artista (id_artista);
CREATE INDEX idx_historico_perfil       ON historico_reproducao (id_perfil);
CREATE INDEX idx_historico_conteudo     ON historico_reproducao (id_conteudo);
CREATE INDEX idx_historico_data         ON historico_reproducao (data_hora_inicio);

-- ============================================================================
-- 2. DML
-- ============================================================================

-- Semente fixa: a carga aleatória fica reproduzível em qualquer execução.
DO $$
BEGIN
    PERFORM setseed(0.4242);
END
$$;

-- 10 planos
INSERT INTO plano (nome, valor_mensal, qualidade_maxima, limite_telas) VALUES
    ('Básico com Anúncios', 9.90,   '720p',  1),
    ('Básico',              19.90,  '720p',  1),
    ('Padrão Mensal',       29.90,  '1080p', 2),
    ('Padrão Anual',        24.99,  '1080p', 2),
    ('Premium Mensal',      49.90,  '4K',    4),
    ('Premium Anual',       39.99,  '4K',    4),
    ('Família Mensal',      59.90,  '4K',    5),
    ('Família Anual',       49.99,  '4K',    5),
    ('Universitário',       14.90,  '1080p', 1),
    ('Mobile',              9.90,   '720p',  1);

-- 1.500 usuários
-- Distribuição ponderada: planos mais baratos têm mais assinantes;
-- Premium/Família juntos representam 30% da base.
INSERT INTO usuario (id_plano, nome, email, data_cadastro, pais)
SELECT
    CASE
        WHEN i % 20 < 4  THEN 1
        WHEN i % 20 < 7  THEN 2
        WHEN i % 20 < 10 THEN 3
        WHEN i % 20 < 12 THEN 4
        WHEN i % 20 < 14 THEN 5
        WHEN i % 20 < 15 THEN 6
        WHEN i % 20 < 17 THEN 7
        WHEN i % 20 < 18 THEN 8
        WHEN i % 20 < 19 THEN 9
        ELSE 10
    END,
    (ARRAY['Ana','Bruno','Carla','Diego','Eduarda','Felipe','Gabriela','Henrique',
           'Isabela','João','Karina','Lucas','Mariana','Nicolas','Olívia','Pedro',
           'Quintina','Rafael','Sofia','Thiago','Ursula','Vitor','Wagner','Yasmin'])[1 + (i % 24)]
    || ' ' ||
    (ARRAY['Silva','Souza','Oliveira','Santos','Pereira','Costa','Rodrigues','Almeida',
           'Nascimento','Lima','Araújo','Fernandes','Carvalho','Gomes','Martins','Rocha',
           'Ribeiro','Alves','Monteiro','Barbosa'])[1 + ((i * 7) % 20)],
    'usuario' || lpad(i::text, 4, '0') || '@exemplo.com',
    DATE '2023-01-01' + ((i * 17) % 1400),
    (ARRAY['Brasil','Portugal','Estados Unidos','Argentina','México',
           'Espanha','Canadá','França','Alemanha','Japão'])[1 + (i % 10)]
FROM generate_series(1, 1500) AS s(i);

-- 2.500 perfis (1 ou 2 perfis por usuário)
INSERT INTO perfil (id_usuario, nome_perfil, infantil, classificacao_maxima)
SELECT
    ((i - 1) % 1500) + 1,
    CASE
        WHEN i <= 1500 THEN 'Principal'
        ELSE (ARRAY['Infantil','Trabalho','Secundário','Família'])[1 + (i % 4)]
    END,
    CASE WHEN i > 1500 AND i % 3 = 0 THEN TRUE ELSE FALSE END,
    CASE
        WHEN i > 1500 AND i % 3 = 0 THEN 10
        ELSE (ARRAY[0, 10, 12, 14, 16, 18])[1 + (i % 6)]
    END
FROM generate_series(1, 2500) AS s(i);

-- 3.000 pagamentos
INSERT INTO pagamento (id_usuario, valor, data_pagamento, status)
SELECT
    u.id_usuario,
    ROUND((pl.valor_mensal * (1 - ((i % 3) * 0.05)))::numeric, 2),
    TIMESTAMP '2024-06-01 00:00:00'
        + ((i * 37) % 540) * INTERVAL '1 day'
        + ((i * 7) % 24) * INTERVAL '1 hour',
    CASE
        WHEN i % 17 = 0 THEN 'ESTORNADO'
        WHEN i % 13 = 0 THEN 'CANCELADO'
        WHEN i % 11 = 0 THEN 'PENDENTE'
        ELSE 'APROVADO'
    END
FROM generate_series(1, 3000) AS s(i)
JOIN usuario AS u
    ON u.id_usuario = ((i - 1) % 1500) + 1
JOIN plano AS pl
    ON pl.id_plano = u.id_plano;

-- 1.800 pagamentos com cartão
INSERT INTO pagamento_cartao (id_pagamento, bandeira, ultimos_4_digitos, parcelas)
SELECT
    i,
    (ARRAY['Visa','Mastercard','Elo','American Express','Hipercard'])[1 + (i % 5)],
    lpad(((i * 37) % 10000)::text, 4, '0'),
    CASE
        WHEN i % 5 = 0 THEN 12
        WHEN i % 3 = 0 THEN 6
        WHEN i % 2 = 0 THEN 3
        ELSE 1
    END
FROM generate_series(1, 1800) AS s(i);

-- 1.200 pagamentos via PIX
INSERT INTO pagamento_pix (id_pagamento, chave_pix, codigo_transacao)
SELECT
    i,
    'pix' || lpad(i::text, 6, '0') || '@exemplo.com',
    'E2E' || lpad(i::text, 10, '0') || upper(substr(md5(i::text), 1, 20))
FROM generate_series(1801, 3000) AS s(i);

-- 1.200 conteúdos
-- Os títulos são únicos: 40 prefixos x 30 substantivos = 1.200 combinações.
INSERT INTO conteudo (titulo, ano_lancamento, classificacao_indicativa, idioma_original, sinopse)
SELECT
    (ARRAY['O Último','A Sombra de','Além do','Código','Noite de',
           'Destino','Entre','A Herança de','O Silêncio de','Vermelho',
           'O Grande','A Lenda de','Depois do','Antes de','O Reino de',
           'A Queda de','O Jogo de','A Cidade de','O Mistério de','A Promessa de',
           'O Caminho de','A Era de','O Filho de','A Filha de','O Retorno de',
           'A Fúria de','O Coração de','A Memória de','O Segredo de','A Vingança de',
           'O Sonho de','A Última','O Primeiro','A Nova','O Velho',
           'A Verdade de','O Preço de','A Força de','O Fim de','A Origem de'])[1 + ((i - 1) / 30)]
    || ' ' ||
    (ARRAY['Horizonte','Império','Fogo','Amanhã','Oceano',
           'Segredo','Tempo','Cidade','Sonho','Abismo',
           'Silêncio','Tempestade','Deserto','Jardim','Labirinto',
           'Espelho','Relógio','Coração','Sangue','Aço',
           'Neblina','Relâmpago','Vulcão','Estrela','Lua',
           'Sol','Inverno','Verão','Outono','Primavera'])[1 + ((i - 1) % 30)],
    1950 + ((i * 7) % 76),
    (ARRAY[0, 10, 12, 14, 16, 18])[1 + (i % 6)],
    (ARRAY['Português','Inglês','Espanhol','Francês','Japonês','Coreano','Alemão','Italiano'])[1 + (i % 8)],
    'Uma narrativa envolvente sobre '
    || (ARRAY['amor','poder','mistério','aventura','família','guerra','esperança','traição'])[1 + (i % 8)]
    || ', ambientada em um mundo onde '
    || (ARRAY['nada é o que parece','o passado cobra suas dívidas','cada escolha tem um preço',
             'a verdade está escondida','novos laços são formados'])[1 + (i % 5)]
    || '.'
FROM generate_series(1, 1200) AS s(i);

-- 800 filmes
INSERT INTO filme (id_conteudo, duracao_minutos, orcamento)
SELECT
    i,
    70 + ((i * 11) % 111),
    ROUND((500000 + ((i * 7919) % 45000000))::numeric, 2)
FROM generate_series(1, 800) AS s(i);

-- 400 séries
INSERT INTO serie (id_conteudo, qtd_temporadas, em_andamento)
SELECT
    i,
    1 + ((i * 3) % 9),
    (i % 4 <> 0)
FROM generate_series(801, 1200) AS s(i);

-- 15 gêneros
INSERT INTO genero (nome, descricao) VALUES
    ('Ação',               'Sequências intensas, perseguições e confrontos físicos.'),
    ('Drama',              'Narrativas focadas em conflitos emocionais e relações humanas.'),
    ('Comédia',            'Histórias leves com humor e situações cômicas.'),
    ('Ficção Científica',  'Tecnologia, futuros alternativos e questionamentos científicos.'),
    ('Terror',             'Atmosferas assustadoras e elementos sobrenaturais.'),
    ('Suspense',           'Tensão crescente, mistérios e reviravoltas inesperadas.'),
    ('Animação',           'Obras produzidas com técnicas de animação.'),
    ('Documentário',       'Produções baseadas em fatos e pessoas reais.'),
    ('Romance',            'Histórias centradas em relacionamentos amorosos.'),
    ('Fantasia',           'Mundos mágicos, criaturas e aventuras épicas.'),
    ('Crime',              'Investigações, máfias e atos criminosos.'),
    ('Aventura',           'Jornadas, exploração e desafios em locais desconhecidos.'),
    ('Mistério',           'Enigmas e segredos que precisam ser desvendados.'),
    ('Biografia',          'Retratos da vida de personalidades reais.'),
    ('Musical',            'Produções que combinam narrativa e números musicais.');

-- 2.400 pares conteúdo-gênero
-- Array ponderado: Drama, Ação e Comédia aparecem mais vezes.
-- Cada conteúdo recebe 2 gêneros diferentes; a PK composta evita repetição.
WITH generos_pesos AS (
    SELECT ARRAY[1,1,1,1, 2,2,2,2,2, 3,3,3,3, 4,4, 5,5, 6,6,
                 7, 8, 9,9, 10,10, 11, 12, 13, 14, 15]::int[] AS ids
),
pares AS (
    SELECT
        c.id_conteudo,
        g.ids[1 + ((c.id_conteudo * 7) % 30)] AS genero_1,
        g.ids[1 + ((c.id_conteudo * 11 + 13) % 30)] AS genero_2
    FROM conteudo AS c
    CROSS JOIN generos_pesos AS g
)
INSERT INTO conteudo_genero (id_conteudo, id_genero)
SELECT
    p.id_conteudo,
    p.genero_1
FROM pares AS p
UNION ALL
SELECT
    p.id_conteudo,
    CASE
        WHEN p.genero_2 = p.genero_1 THEN (p.genero_1 % 15) + 1
        ELSE p.genero_2
    END
FROM pares AS p;

-- 100 artistas
-- Nomes únicos: 20 nomes x 20 sobrenomes, combinados em blocos de 5.
INSERT INTO artista (nome, nacionalidade, data_nascimento)
SELECT
    (ARRAY['Ana','Carlos','Beatriz','Daniel','Elena','Fernando','Giovana','Hugo',
           'Ingrid','Javier','Katia','Luis','Mônica','Nathan','Olga','Paulo',
           'Renata','Sérgio','Tatiana','Ubiratan'])[1 + ((i - 1) % 20)]
    || ' ' ||
    (ARRAY['Almeida','Barros','Castro','Duarte','Esteves','Ferreira','Garcia','Henriques',
           'Ibarra','Jimenez','Klein','Lopes','Macedo','Nogueira','Ortega','Pinto',
           'Quaresma','Ramos','Siqueira','Teixeira'])[1 + (((i - 1) / 5) % 20)],
    (ARRAY['Brasil','Portugal','Argentina','México','Espanha',
           'Estados Unidos','França','Itália','Chile','Colômbia'])[1 + (i % 10)],
    DATE '1940-01-01' + ((i * 613) % 22000)
FROM generate_series(1, 100) AS s(i);

-- 3.000 vínculos conteúdo-artista
INSERT INTO conteudo_artista (id_conteudo, id_artista, funcao, personagem)
SELECT
    c.id_conteudo,
    CASE
        WHEN k = 0 THEN ((c.id_conteudo * 3) % 100) + 1
        ELSE ((c.id_conteudo * 7 + 11) % 100) + 1
    END,
    'Ator',
    'Personagem ' || (k + 1)
FROM conteudo AS c
CROSS JOIN generate_series(0, 1) AS s(k);

INSERT INTO conteudo_artista (id_conteudo, id_artista, funcao, personagem)
SELECT
    c.id_conteudo,
    ((c.id_conteudo * 13 + 5) % 100) + 1,
    'Diretor',
    NULL
FROM conteudo AS c
WHERE c.id_conteudo <= 600;

-- 12.000 registros de histórico de reprodução
-- Estratégia:
--   * os 1.200 primeiros registros cobrem todos os conteúdos (1 por conteúdo);
--   * 40% dos demais priorizam 240 conteúdos mais populares;
--   * perfil, conclusão e dispositivo têm variação realista;
--   * o dispositivo principal é definido pelo perfil, com 20% de variação.
WITH base AS MATERIALIZED (
    SELECT
        i,
        1 + floor(random() * 2500)::int AS id_perfil,
        random() AS sorteio_conteudo,
        random() AS sorteio_popular,
        random() AS sorteio_conclusao
    FROM generate_series(1, 12000) AS s(i)
)
INSERT INTO historico_reproducao
    (id_perfil, id_conteudo, data_hora_inicio, tempo_assistido_min, concluido, dispositivo)
SELECT
    pf.id_perfil,
    CASE
        WHEN b.i <= 1200 THEN b.i
        WHEN b.sorteio_popular < 0.40 THEN 5 * (1 + floor(b.sorteio_conteudo * 240)::int)
        ELSE 1 + floor(b.sorteio_conteudo * 1200)::int
    END AS id_conteudo,
    TIMESTAMP '2025-01-01 00:00:00'
        + ((b.i * 29) % 700) * INTERVAL '1 day'
        + ((b.i * 13) % 24) * INTERVAL '1 hour'
        + ((b.i * 7) % 60) * INTERVAL '1 minute',
    CASE d.dispositivo
        WHEN 'Smart TV' THEN 60 + ((b.i * 37) % 121)
        WHEN 'Mobile'   THEN 15 + ((b.i * 23) % 76)
        WHEN 'Web'      THEN 30 + ((b.i * 29) % 121)
        WHEN 'Console'  THEN 45 + ((b.i * 31) % 136)
        ELSE 20 + ((b.i * 19) % 101)
    END AS tempo_assistido_min,
    (b.sorteio_conclusao < 0.75) AS concluido,
    d.dispositivo
FROM base AS b
JOIN perfil AS pf
    ON pf.id_perfil = b.id_perfil
CROSS JOIN LATERAL (
    SELECT (ARRAY['Smart TV','Smart TV','Smart TV','Smart TV','Smart TV',
                  'Mobile','Mobile','Mobile','Web','Web','Console','Tablet'])
           [1 + (CASE WHEN b.i % 5 = 0 THEN (b.i % 12) ELSE (pf.id_perfil % 12) END)] AS dispositivo
) AS d;

COMMIT;

ANALYZE;

-- ============================================================================
-- 3. DQL
-- ============================================================================

-- ----------------------------------------------------------------------------
-- CONSULTA 1: Ranking dos gêneros mais assistidos (em horas)

-- Objetivo: identificar quais gêneros concentram o maior volume de horas
-- consumidas, apoiando decisões de aquisição e produção de conteúdo.

-- Lógica: percorre gênero -> conteúdo_genero -> conteúdo -> histórico,
-- agrega minutos por gênero e converte para horas com ROUND.
-- ----------------------------------------------------------------------------
SELECT
    g.id_genero                              AS id_genero,
    g.nome                                   AS nome_genero,
    COUNT(DISTINCT c.id_conteudo)            AS total_conteudos,
    COUNT(h.id_historico)                    AS total_reproducoes,
    ROUND(SUM(h.tempo_assistido_min) / 60.0, 2) AS total_horas_assistidas
FROM genero AS g
JOIN conteudo_genero AS cg
    ON cg.id_genero = g.id_genero
JOIN conteudo AS c
    ON c.id_conteudo = cg.id_conteudo
JOIN historico_reproducao AS h
    ON h.id_conteudo = c.id_conteudo
GROUP BY
    g.id_genero,
    g.nome
ORDER BY
    total_horas_assistidas DESC,
    nome_genero ASC;

-- ----------------------------------------------------------------------------
-- CONSULTA 2: Filmes mais concluídos por assinantes Premium ou Família

-- Objetivo: medir quais filmes têm maior volume de conclusões entre os planos
-- de maior valor, orientando campanhas de retenção desse público.

-- Lógica: filtra planos com ILIKE, considera apenas histórico concluído e
-- agrega os dois tipos de plano por filme, aplicando HAVING para manter
-- títulos com volume relevante (evita repetir o mesmo filme por plano).
-- ----------------------------------------------------------------------------
SELECT
    f.id_conteudo                            AS id_filme,
    c.titulo                                 AS titulo_filme,
    COUNT(h.id_historico)                    AS total_conclusoes,
    COUNT(DISTINCT pf.id_perfil)             AS perfis_distintos,
    ROUND(AVG(h.tempo_assistido_min), 2)     AS media_minutos_assistidos,
    ROUND(AVG(f.duracao_minutos), 2)         AS media_duracao_filme
FROM plano AS p
JOIN usuario AS u
    ON u.id_plano = p.id_plano
JOIN perfil AS pf
    ON pf.id_usuario = u.id_usuario
JOIN historico_reproducao AS h
    ON h.id_perfil = pf.id_perfil
JOIN conteudo AS c
    ON c.id_conteudo = h.id_conteudo
JOIN filme AS f
    ON f.id_conteudo = c.id_conteudo
WHERE
    h.concluido = TRUE
    AND (p.nome ILIKE '%Premium%' OR p.nome ILIKE '%Família%')
GROUP BY
    f.id_conteudo,
    c.titulo
HAVING
    COUNT(h.id_historico) >= 5
ORDER BY
    total_conclusoes DESC,
    titulo_filme ASC
LIMIT 25;

-- ----------------------------------------------------------------------------
-- CONSULTA 3: Faturamento mensal no cartão (à vista vs. parcelado)

-- Objetivo: acompanhar a evolução mensal da receita aprovada no cartão,
-- comparando o comportamento de pagamentos à vista e parcelados por plano.

-- Lógica: agrupa por mês (DATE_TRUNC/TO_CHAR), plano e modalidade (CASE),
-- somando valores e contando transações aprovadas.
-- ----------------------------------------------------------------------------
SELECT
    DATE_TRUNC('month', pg.data_pagamento)::date AS mes_referencia,
    TO_CHAR(pg.data_pagamento, 'YYYY-MM')        AS ano_mes,
    pl.nome                                      AS nome_plano,
    CASE
        WHEN pc.parcelas = 1 THEN 'À vista'
        ELSE 'Parcelado'
    END                                          AS modalidade,
    COUNT(pg.id_pagamento)                       AS quantidade_pagamentos,
    ROUND(SUM(pg.valor), 2)                      AS faturamento_total,
    ROUND(AVG(pg.valor), 2)                      AS ticket_medio
FROM plano AS pl
JOIN usuario AS u
    ON u.id_plano = pl.id_plano
JOIN pagamento AS pg
    ON pg.id_usuario = u.id_usuario
JOIN pagamento_cartao AS pc
    ON pc.id_pagamento = pg.id_pagamento
WHERE
    pg.status = 'APROVADO'
GROUP BY
    DATE_TRUNC('month', pg.data_pagamento),
    TO_CHAR(pg.data_pagamento, 'YYYY-MM'),
    pl.nome,
    CASE
        WHEN pc.parcelas = 1 THEN 'À vista'
        ELSE 'Parcelado'
    END
ORDER BY
    mes_referencia DESC,
    faturamento_total DESC;

-- ----------------------------------------------------------------------------
-- CONSULTA 4: Top 15 artistas em séries em andamento com mais visualizações

-- Objetivo: destacar os artistas com maior alcance em séries ativas, apoiando
-- decisões de renovação, merchandising e campanhas promocionais.

-- Lógica: parte de artista, passa pelo elenco (conteudo_artista) e pela série,
-- conta visualizações e perfis distintos e limita o ranking aos 15 primeiros.
-- ----------------------------------------------------------------------------
SELECT
    UPPER(a.nome)                            AS nome_artista,
    a.nacionalidade                          AS nacionalidade,
    COUNT(DISTINCT h.id_historico)           AS total_visualizacoes,
    COUNT(DISTINCT h.id_perfil)              AS perfis_distintos,
    COUNT(DISTINCT c.id_conteudo)            AS series_distintas
FROM artista AS a
JOIN conteudo_artista AS ca
    ON ca.id_artista = a.id_artista
JOIN conteudo AS c
    ON c.id_conteudo = ca.id_conteudo
JOIN serie AS s
    ON s.id_conteudo = c.id_conteudo
JOIN historico_reproducao AS h
    ON h.id_conteudo = c.id_conteudo
WHERE
    s.em_andamento = TRUE
GROUP BY
    a.id_artista,
    a.nome,
    a.nacionalidade
ORDER BY
    total_visualizacoes DESC,
    nome_artista ASC
LIMIT 15;

-- ----------------------------------------------------------------------------
-- CONSULTA 5: Consumo por dispositivo entre usuários que pagaram via PIX

-- Objetivo: entender em quais dispositivos o público PIX mais consome
-- conteúdo, orientando investimentos em apps e experiência multiplataforma.

-- Lógica: seleciona um pagamento PIX aprovado por usuário (evitando
-- duplicidade), agrupa por dispositivo e ano e calcula estatísticas de tempo.
-- ----------------------------------------------------------------------------
WITH usuarios_pix AS (
    SELECT
        pg.id_usuario          AS id_usuario,
        MIN(pg.id_pagamento)   AS id_pagamento
    FROM pagamento AS pg
    JOIN pagamento_pix AS pp
        ON pp.id_pagamento = pg.id_pagamento
    WHERE
        pg.status = 'APROVADO'
    GROUP BY
        pg.id_usuario
)
SELECT
    COALESCE(h.dispositivo, 'Não informado')      AS dispositivo,
    EXTRACT(YEAR FROM h.data_hora_inicio)::int    AS ano,
    COUNT(DISTINCT u.id_usuario)                  AS usuarios_distintos,
    COUNT(DISTINCT h.id_historico)                AS total_reproducoes,
    COALESCE(ROUND(AVG(h.tempo_assistido_min), 2), 0) AS media_minutos_assistidos,
    MIN(h.tempo_assistido_min)                    AS minimo_minutos,
    MAX(h.tempo_assistido_min)                    AS maximo_minutos
FROM usuario AS u
JOIN usuarios_pix AS up
    ON up.id_usuario = u.id_usuario
JOIN pagamento AS pg
    ON pg.id_pagamento = up.id_pagamento
JOIN pagamento_pix AS pp
    ON pp.id_pagamento = pg.id_pagamento
JOIN perfil AS pf
    ON pf.id_usuario = u.id_usuario
JOIN historico_reproducao AS h
    ON h.id_perfil = pf.id_perfil
GROUP BY
    h.dispositivo,
    EXTRACT(YEAR FROM h.data_hora_inicio)
ORDER BY
    ano DESC,
    total_reproducoes DESC;
