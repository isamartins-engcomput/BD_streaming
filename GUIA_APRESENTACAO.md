# Guia de Apresentação — Plataforma de Streaming

> **Objetivo deste guia:** ajudar o grupo a **entender e explicar** o projeto, não apenas mostrar código.
> O professor quer ouvir o **“como”** e o **“porquê”** de cada decisão.
>
> **Artefatos oficiais já prontos em `/home/vtr/Downloads`:**
> - `projeto_streaming.sql`
> - `projeto_streaming.dbm`
> - `diagrama_relacional.png`
>
> **Material de apoio (não é entrega oficial):**
> - `GUIA_APRESENTACAO.md` (este arquivo)
> - `consultas_didaticas.sql` (versões intermediárias das consultas para demonstrar no psql)

---

## 1. Visão geral em 30 segundos

O projeto modela uma **plataforma de streaming de filmes e séries**, parecida com Netflix, Prime Video etc.

A plataforma precisa controlar:

- **planos** comerciais;
- **usuários** assinantes e seus **perfis**;
- **pagamentos** feitos por cartão ou PIX;
- **catálogo** de filmes e séries, com gêneros e artistas;
- **histórico de reprodução** por perfil.

A pergunta central do trabalho é:

> “Como organizar esses dados sem repetição desnecessária, com integridade e de forma que seja possível responder a perguntas reais de negócio?”

As cinco consultas finais mostram exatamente isso:

1. quais gêneros rendem mais horas assistidas;
2. quais filmes são mais concluídos pelos planos Premium/Família;
3. como evolui o faturamento mensal no cartão (à vista × parcelado);
4. quais artistas têm mais audiência em séries em andamento;
5. como os usuários que pagam por PIX consomem por dispositivo.

---

## 2. O modelo relacional em linguagem simples

### 2.1 Por que 14 tabelas?

O mínimo pedido era 10 tabelas interconectadas. Chegamos a 14 porque separamos:

| Grupo | Tabelas | Papel |
|---|---|---|
| Contas | `plano`, `usuario`, `perfil` | quem assina, qual plano e quais perfis existem |
| Financeiro | `pagamento`, `pagamento_cartao`, `pagamento_pix` | transações e especialização por forma de pagamento |
| Catálogo | `conteudo`, `filme`, `serie`, `genero`, `conteudo_genero`, `artista`, `conteudo_artista` | catálogo, tipos de conteúdo, gêneros e elenco |
| Consumo | `historico_reproducao` | o que cada perfil assistiu, quando e em qual dispositivo |

**Conta simples:** 8 tabelas “principais” + 4 tabelas de subtipo + 2 tabelas associativas = **14**.

### 2.2 As duas especializações

O trabalho exige de 2 a 3 especializações. Usamos exatamente 2, ambas mapeadas como **Tabela por Subtipo**.

#### Especialização 1 — `pagamento`

- `pagamento` guarda o que é comum: usuário, valor, data e status.
- `pagamento_cartao` guarda só o que é específico de cartão: bandeira, últimos 4 dígitos e parcelas.
- `pagamento_pix` guarda só o que é específico de PIX: chave e código da transação.

**Por que não colocar tudo em uma tabela só?**

Se `pagamento` tivesse `bandeira`, `parcelas`, `chave_pix` e `codigo_transacao`, cada pagamento teria várias colunas `NULL` — um cartão não tem chave PIX e um PIX não tem bandeira. Isso enfraquece as restrições `NOT NULL` e `CHECK`, além de misturar conceitos diferentes.

**Como garantimos a relação 1:1?**

A chave primária do subtipo também é chave estrangeira para a superclasse:

```sql
CREATE TABLE pagamento_cartao (
    id_pagamento INT PRIMARY KEY,
    ...
    FOREIGN KEY (id_pagamento) REFERENCES pagamento(id_pagamento)
);
```

Como `id_pagamento` é PK (único) e FK, cada pagamento tem **no máximo um** complemento de cartão. O mesmo vale para PIX.

> **Ponto importante para a apresentação:** o banco garante “no máximo um” subtipo por superclasse. Ele não garante sozinho que **todo** pagamento tenha um subtipo. Essa cobertura total é garantida pelo processo que insere os dados (aqui, o script). Em um sistema real, poderia ser reforçada com trigger ou procedure. Falar isso mostra maturidade.

#### Especialização 2 — `conteudo`

- `conteudo` guarda o que é comum: título, ano, classificação, idioma e sinopse.
- `filme` guarda duração e orçamento.
- `serie` guarda quantidade de temporadas e se está em andamento.

Mesma lógica: `filme.id_conteudo` e `serie.id_conteudo` são **PK e FK**. Isso evita que um filme tenha colunas de série e vice-versa.

> **Cuidado conceitual:** o modelo não impede que o mesmo `id_conteudo` apareça em `filme` **e** em `serie`, porque são tabelas diferentes. Na prática, o script gera cada ID em apenas um subtipo. Se quiséssemos impedir isso no banco, precisaríamos de uma constraint adicional/trigger. Vale mencionar como limitação do mapeamento.

### 2.3 Os dois relacionamentos N:N

#### N:N 1 — `conteudo` × `genero`

Um conteúdo pode ter vários gêneros; um gênero pode estar em vários conteúdos.

A tabela `conteudo_genero` resolve isso:

- PK composta: `(id_conteudo, id_genero)`;
- duas FKs;
- a PK impede o mesmo par repetido.

**Por que não usar uma coluna `genero` dentro de `conteudo`?**

Porque um conteúdo teria apenas um gênero e haveria repetição de nomes de gênero. A tabela associativa permite vários gêneros sem redundância.

#### N:N 2 — `conteudo` × `artista`

Um conteúdo tem vários artistas; um artista participa de vários conteúdos.

A tabela `conteudo_artista` tem:

- PK composta: `(id_conteudo, id_artista, funcao)`;
- `funcao` (`Ator`, `Diretor`, `Roteirista` etc.);
- `personagem` (pode ser `NULL` para diretor).

**Por que `funcao` faz parte da PK?**

Porque o **mesmo artista** pode ter **mais de uma função** no mesmo conteúdo. Por exemplo, a mesma pessoa pode ser atriz e diretora do mesmo filme. Se `funcao` não estivesse na PK, o banco impediria esse segundo papel.

### 2.4 Cardinalidades — mapa para explicar no vídeo

| Relacionamento | Cardinalidade | Como está implementado |
|---|---|---|
| `plano` → `usuario` | 1:N | `usuario.id_plano` é FK |
| `usuario` → `perfil` | 1:N | `perfil.id_usuario` é FK |
| `usuario` → `pagamento` | 1:N | `pagamento.id_usuario` é FK |
| `pagamento` → `pagamento_cartao` | 1:1 | PK do subtipo é FK da superclasse |
| `pagamento` → `pagamento_pix` | 1:1 | PK do subtipo é FK da superclasse |
| `conteudo` → `filme` | 1:1 | PK do subtipo é FK da superclasse |
| `conteudo` → `serie` | 1:1 | PK do subtipo é FK da superclasse |
| `conteudo` ↔ `genero` | N:N | `conteudo_genero` |
| `conteudo` ↔ `artista` | N:N | `conteudo_artista` |
| `perfil` → `historico_reproducao` | 1:N | `historico_reproducao.id_perfil` é FK |
| `conteudo` → `historico_reproducao` | 1:N | `historico_reproducao.id_conteudo` é FK |

**Frase pronta para o vídeo:**

> “O histórico aponta para o perfil, e não diretamente para o usuário, porque o consumo é por perfil. Um usuário pode ter vários perfis — infantil, trabalho, família — e cada um tem seu próprio histórico.”

### 2.5 Integridade: o que cada recurso protege

| Recurso | Exemplo no projeto | Para que serve |
|---|---|---|
| `PRIMARY KEY` | `plano.id_plano` | identificar cada linha de forma única |
| `FOREIGN KEY` | `usuario.id_plano` | impedir usuário com plano inexistente |
| `NOT NULL` | `usuario.email` | evitar dado essencial vazio |
| `UNIQUE` | `usuario.email`, `plano.nome`, `genero.nome` | impedir duplicidade de negócio |
| `CHECK` | `valor_mensal > 0`, `status IN (...)` | impedir valores inválidos |
| `ON DELETE CASCADE` | subtipos e histórico | ao apagar o pai, apagar dependentes |
| Índices | FKs e `historico.data_hora_inicio` | acelerar junções e filtros por data |

> **Pergunta provável:** “Por que usar `ON DELETE CASCADE`?”
> Resposta curta: para simplificar o comportamento do protótipo: se um pagamento é removido, seu detalhe de cartão/PIX não faz sentido sozinho; se um conteúdo é removido, seu histórico e vínculos também não. Em produção, poderíamos preferir `RESTRICT` ou exclusão lógica, dependendo da política de auditoria.

### 2.6 Como os dados foram gerados

Usamos `generate_series()` para gerar volume de forma **determinística e reproduzível**.

- `plano`: 10 registros explícitos;
- `genero`: 15 registros explícitos;
- `usuario`: 1.500;
- `perfil`: 2.500;
- `pagamento`: 3.000;
- `pagamento_cartao`: 1.800 (IDs 1–1800);
- `pagamento_pix`: 1.200 (IDs 1801–3000);
- `conteudo`: 1.200;
- `filme`: 800 (IDs 1–800);
- `serie`: 400 (IDs 801–1200);
- `conteudo_genero`: 2.400 pares únicos;
- `artista`: 100;
- `conteudo_artista`: 3.000 vínculos;
- `historico_reproducao`: 12.000.

**Por que não usar `random()` puro?**

Porque queremos que o script rode igual em qualquer máquina, sem risco de gerar e-mail duplicado, código PIX repetido ou par N:N duplicado. As fórmulas com `%` (módulo) distribuem os IDs e deixam o resultado previsível.

**Exemplos para citar:**

```sql
-- 2.400 pares únicos: 2 gêneros por conteúdo
((c.id_conteudo + k * 5) % 15) + 1
```

```sql
-- 12.000 históricos distribuídos entre 2.500 perfis
((i * 7 - 1) % 2500) + 1
```

```sql
-- código de transação único
'E2E' || lpad(i::text, 10, '0') || upper(substr(md5(i::text), 1, 20))
```

**Volumetria exigida:**

- 1 tabela com 10.000+ → `historico_reproducao` com 12.000;
- 3 outras com 1.000+ → `usuario` (1.500), `perfil` (2.500), `pagamento` (3.000), `conteudo` (1.200);
- demais com 10+ → todas atendem (`plano` 10, `genero` 15 etc.).

---

## 3. Roteiro do vídeo — 25 a 30 minutos

> **Regras de ouro:** todos os integrantes precisam aparecer com **voz e imagem**; a divisão deve ser equilibrada; não leiam código linha por linha; expliquem o raciocínio.

### 3.1 Divisão sugerida (4 integrantes)

| Tempo | Quem | Conteúdo | O que mostrar na tela |
|---|---|---|---|
| 0:00–3:00 | Integrante 1 | Abertura, propósito do projeto e perguntas de negócio | Câmera + slide com o tema (sem código) |
| 3:00–7:00 | Integrante 1 | Visão geral do modelo: módulos, 14 tabelas, PKs, FKs e cardinalidades | `diagrama_relacional.png` |
| 7:00–14:00 | Integrante 2 | Especializações, N:N, chaves compostas e integridade | Diagrama com zoom nas partes |
| 14:00–21:00 | Integrante 3 | DDL, DML, `generate_series` e volumetria | `psql` + trechos do SQL |
| 21:00–28:00 | Integrante 4 | As 5 consultas: raciocínio, JOINs, GROUP BY, filtros | `psql` + consultas |
| 28:00–29:30 | Todos | Limitações, aprendizados e encerramento | Câmera dos quatro |
| 29:30–30:00 | — | Margem de segurança | — |

**Se o grupo tiver 3 integrantes:** juntar “visão geral” com “especializações/N:N” e distribuir as consultas entre os outros dois; manter todos falando e aparecendo.

### 3.2 O que falar em cada bloco

#### Bloco 1 — Abertura e propósito (3 min)

- “Nosso projeto modela uma plataforma de streaming de filmes e séries.”
- “O problema: controlar planos, assinantes, perfis, pagamentos, catálogo e consumo sem repetir dados.”
- “As perguntas de negócio que motivaram o modelo são...”
- **Não mostrar código ainda.** O professor pediu que a introdução seja uma visão geral.

#### Bloco 2 — Visão geral do modelo (4 min)

- Mostrar o diagrama inteiro.
- “Temos quatro módulos: Contas, Financeiro, Catálogo e Consumo.”
- “As chaves primárias identificam cada registro; as estrangeiras representam os relacionamentos.”
- Explicar 2 ou 3 relações no diagrama:
  - `usuario.id_plano` → `plano`;
  - `perfil.id_usuario` → `usuario`;
  - `historico.id_perfil` → `perfil`.
- Dizer as cardinalidades com palavras: “um plano tem vários usuários; cada usuário tem um plano”.

#### Bloco 3 — Especializações e N:N (7 min)

- Explicar o problema antes da solução:
  - “Se eu juntar cartão e PIX na mesma tabela, vou ter muitos `NULL` e regras fracas.”
  - “Se eu colocar gênero como uma coluna em `conteudo`, cada conteúdo terá só um gênero.”
- Mostrar o mapeamento:
  - PK do subtipo = FK da superclasse → 1:1;
  - tabela associativa com PK composta → N:N.
- Explicar `funcao` na PK de `conteudo_artista`.
- Citar a limitação da cobertura total da especialização (o banco não obriga todo pagamento a ter subtipo sem trigger).
- Mostrar as constraints `CHECK` e `UNIQUE` no diagrama.

#### Bloco 4 — DDL/DML no psql (7 min)

Comandos sugeridos:

```bash
createdb streaming_db
psql -d streaming_db -v ON_ERROR_STOP=1 -f projeto_streaming.sql
psql -d streaming_db -c "\dt"
```

No `psql`, mostrar:

```sql
SELECT count(*) FROM historico_reproducao;
SELECT count(*) FROM pagamento;
SELECT count(*) FROM usuario;
```

- Explicar que o script tem `BEGIN/COMMIT` e roda com `ON_ERROR_STOP`.
- Mostrar **um** trecho de `CREATE TABLE` com PK/FK/CHECK.
- Mostrar **um** trecho de `generate_series` e explicar a fórmula.
- Não passar por todos os INSERTs; destacar a lógica.

#### Bloco 5 — Consultas (7 min)

Para cada consulta, falar nesta ordem:

1. **Pergunta de negócio**;
2. **Caminho das tabelas** (quais JOINs e por quê);
3. **Filtro/Grupo/Agregação**;
4. **Ordenação**;
5. **O que o resultado mostra**.

Executar pelo menos a Consulta 1 e a Consulta 5 no `psql`; as outras podem ser explicadas com o SQL na tela.

#### Bloco 6 — Encerramento (1,5 min)

- “O modelo atende ao mínimo de 10 tabelas, tem 2 especializações e 2 N:N.”
- “As 5 consultas usam pelo menos 4 tabelas, alias, JOIN, ORDER BY, GROUP BY, agregações e funções nativas.”
- “Limitações: não modelamos episódios, não controlamos o cronograma de parcelas e a cobertura total das especializações é garantida pela carga, não por trigger.”
- “Aprendemos a pensar primeiro no negócio e depois no SQL.”

### 3.3 Dica de gravação

- Gravem em chamada com todos os câmeras ligadas **ou** cada um grava sua parte com webcam no canto e edita depois.
- Deixem o diagrama em tamanho legível; aumentem o zoom no `psql`.
- Evitem ler o código; apontem para as partes enquanto explicam.
- Testem o link do vídeo em uma janela anônima antes de enviar.

---

## 4. Como explicar as 5 consultas

> O arquivo `consultas_didaticas.sql` tem versões intermediárias para mostrar a evolução. Usem o script oficial para o resultado final.

### Consulta 1 — Gêneros mais assistidos

**Pergunta:** quais gêneros concentram mais horas?

**Caminho:** `genero` → `conteudo_genero` → `conteudo` → `historico_reproducao`.

**Raciocínio:**

- cada conteúdo pode ter mais de um gênero;
- o histórico tem uma linha por reprodução;
- somamos `tempo_assistido_min`, dividimos por 60 e arredondamos;
- `COUNT(DISTINCT c.id_conteudo)` conta conteúdos sem repetir;
- `COUNT(h.id_historico)` conta reproduções.

**Ponto para comentar:** um mesmo conteúdo com dois gêneros conta suas horas nos dois gêneros. Isso é correto para um **ranking por gênero**, mas não serve para somar o total global da plataforma.

### Consulta 2 — Filmes concluídos em planos Premium/Família

**Pergunta:** quais filmes são mais concluídos pelos assinantes de maior valor?

**Caminho:** `plano` → `usuario` → `perfil` → `historico` → `conteudo` → `filme`.

**Raciocínio:**

- `WHERE h.concluido = TRUE` mantém só conclusões;
- `ILIKE` filtra “Premium” e “Família” sem exigir maiúsculas/minúsculas;
- `GROUP BY` por filme e plano;
- `HAVING COUNT(...) >= 5` exige volume mínimo;
- `AVG` mostra tempo médio assistido e duração média do filme.

**Ponto para comentar:** o agrupamento é por **filme + plano**. Se quiséssemos um ranking único por filme, seria preciso tirar `p.nome` do `GROUP BY` ou usar uma subconsulta.

### Consulta 3 — Faturamento mensal no cartão

**Pergunta:** como evolui o faturamento aprovado no cartão, comparando à vista e parcelado?

**Caminho:** `plano` → `usuario` → `pagamento` → `pagamento_cartao`.

**Raciocínio:**

- `WHERE status = 'APROVADO'` remove pendentes/cancelados/estornados;
- `DATE_TRUNC('month', ...)` agrupa por mês;
- `TO_CHAR(..., 'YYYY-MM')` gera rótulo legível;
- `CASE WHEN parcelas = 1` classifica a modalidade;
- `SUM` e `COUNT` calculam faturamento e quantidade;
- `ORDER BY mês DESC` mostra o mais recente primeiro.

**Ponto para comentar:** o valor é reconhecido no mês do pagamento. Não estamos controlando o cronograma de parcelas; para fluxo de caixa futuro, o modelo precisaria de uma tabela de parcelas.

### Consulta 4 — Top 15 artistas em séries em andamento

**Pergunta:** quais artistas têm mais audiência em séries ainda em produção?

**Caminho:** `artista` → `conteudo_artista` → `conteudo` → `serie` → `historico`.

**Raciocínio:**

- `WHERE s.em_andamento = TRUE` mantém só séries ativas;
- `COUNT(DISTINCT h.id_historico)` evita contar a mesma reprodução duas vezes;
- `COUNT(DISTINCT h.id_perfil)` mostra alcance em perfis;
- `COUNT(DISTINCT c.id_conteudo)` mostra em quantas séries o artista aparece;
- `UPPER` padroniza o nome;
- `LIMIT 15` fecha o ranking.

**Ponto para comentar:** o mesmo artista pode ter mais de uma função no mesmo conteúdo (ator e diretor). O `DISTINCT` evita inflar a audiência por causa disso.

### Consulta 5 — Consumo por dispositivo de usuários PIX

**Pergunta:** quem paga por PIX consome mais em qual dispositivo?

**Caminho:** `usuario` → `pagamento` → `pagamento_pix` → `perfil` → `historico`.

**Raciocínio:**

- a CTE `usuarios_pix` escolhe **um** pagamento PIX aprovado por usuário;
- isso evita multiplicar o histórico por causa de vários pagamentos;
- depois agrupamos por dispositivo e ano;
- `AVG`, `MIN` e `MAX` resumem o tempo assistido;
- `EXTRACT(YEAR FROM ...)` separa os anos;
- `COALESCE` protege contra dispositivo nulo.

**Ponto para comentar:** se juntássemos `pagamento_pix` diretamente sem a CTE, um usuário com dois PIX teria cada linha de histórico duplicada, inflando as médias. Essa é a principal armadilha da consulta.

---

## 5. Perguntas prováveis do professor

| Pergunta | Resposta curta |
|---|---|
| Por que 14 tabelas e não 10? | 8 principais + 4 subtipos + 2 associativas; o mínimo era 10, mas o modelo ficou mais claro assim. |
| Por que separar `pagamento` e `conteudo` em superclasse/subtipo? | Os subtipos têm atributos próprios; a tabela única teria muitos `NULL` e regras fracas. |
| Como garantir 1:1? | A PK do subtipo é também FK da superclasse; o valor é único. |
| O banco garante que todo pagamento tem subtipo? | Não sozinho; a carga garante. Em produção, trigger/procedure ou modelagem alternativa. |
| Por que `funcao` está na PK de `conteudo_artista`? | O mesmo artista pode ter mais de uma função no mesmo conteúdo. |
| Por que o histórico aponta para `perfil` e não `usuario`? | O consumo é por perfil; um usuário pode ter vários perfis. |
| Por que `ON DELETE CASCADE`? | Simplifica o protótipo; dependentes sem o pai não fazem sentido. Em produção, avaliar auditoria e `RESTRICT`. |
| Por que `generate_series`? | Gerar volume de forma rápida, determinística e reproduzível. |
| Por que `HAVING` na Consulta 2? | Porque filtra **depois** da agregação; `WHERE` filtra linhas antes. |
| Por que `COUNT(DISTINCT)` na Consulta 4? | Evita contar a mesma reprodução/perfil várias vezes por causa de múltiplos papéis do artista. |
| Por que CTE na Consulta 5? | Para escolher um PIX por usuário e evitar duplicação do histórico. |
| Qual a diferença entre `COUNT(*)` e `COUNT(coluna)`? | `COUNT(*)` conta linhas; `COUNT(coluna)` ignora `NULL`. Nas consultas usamos colunas que são PK, então o resultado é equivalente. |
| O que é o grão de cada consulta? | Q1: gênero; Q2: filme + plano; Q3: mês + plano + modalidade; Q4: artista; Q5: dispositivo + ano. |
| Por que `COALESCE` se `dispositivo` é `NOT NULL`? | É defensivo: se o schema mudar ou a consulta usar `LEFT JOIN`, o resultado continua seguro. |
| Por que `DATE_TRUNC` e `TO_CHAR` juntos? | `DATE_TRUNC` agrupa por mês; `TO_CHAR` só formata o rótulo. |

---

## 6. Checklist antes de enviar

- [ ] Substituir a primeira linha do `.sql` pelos **nomes reais** dos 3 ou 4 integrantes.
- [ ] Confirmar que o grupo tem 3 ou 4 pessoas.
- [ ] Rodar o script em um banco limpo com `ON_ERROR_STOP=1`.
- [ ] Conferir as contagens das 14 tabelas.
- [ ] Executar as 5 consultas e conferir se todas retornam linhas.
- [ ] Abrir o `.dbm` no pgModeler e conferir as 14 tabelas/relacionamentos.
- [ ] Exportar/anexar o `diagrama_relacional.png`.
- [ ] Gravar o vídeo de 25–30 min com todos os integrantes (voz e imagem).
- [ ] Testar o link do vídeo em janela anônima.
- [ ] Enviar **um único integrante** com os três itens: diagrama (print + arquivo), `.sql` em texto puro e link do vídeo.
- [ ] Não enviar o script em PDF/Word.

---

## 7. Comandos úteis para a demonstração no psql

```bash
# criar o banco (uma vez)
createdb streaming_db

# executar o script
psql -d streaming_db -v ON_ERROR_STOP=1 -f projeto_streaming.sql

# entrar no psql
psql -d streaming_db
```

Dentro do `psql`:

```sql
\dt

SELECT count(*) AS planos FROM plano;
SELECT count(*) AS usuarios FROM usuario;
SELECT count(*) AS historicos FROM historico_reproducao;

-- contagem das 14 tabelas em uma única saída
SELECT 'plano' AS tabela, count(*) FROM plano
UNION ALL SELECT 'usuario', count(*) FROM usuario
UNION ALL SELECT 'perfil', count(*) FROM perfil
UNION ALL SELECT 'pagamento', count(*) FROM pagamento
UNION ALL SELECT 'pagamento_cartao', count(*) FROM pagamento_cartao
UNION ALL SELECT 'pagamento_pix', count(*) FROM pagamento_pix
UNION ALL SELECT 'conteudo', count(*) FROM conteudo
UNION ALL SELECT 'filme', count(*) FROM filme
UNION ALL SELECT 'serie', count(*) FROM serie
UNION ALL SELECT 'genero', count(*) FROM genero
UNION ALL SELECT 'conteudo_genero', count(*) FROM conteudo_genero
UNION ALL SELECT 'artista', count(*) FROM artista
UNION ALL SELECT 'conteudo_artista', count(*) FROM conteudo_artista
UNION ALL SELECT 'historico_reproducao', count(*) FROM historico_reproducao
ORDER BY 1;
```

Para rodar as consultas didáticas:

```bash
psql -d streaming_db -f consultas_didaticas.sql
```

---

## 8. Resumo final para decorar

1. **Problema:** organizar uma plataforma de streaming com planos, perfis, pagamentos, catálogo e consumo.
2. **Modelo:** 14 tabelas em 4 módulos.
3. **Especializações:** `pagamento` → cartão/PIX; `conteudo` → filme/série; PK do subtipo = FK da superclasse.
4. **N:N:** conteúdo↔gênero e conteúdo↔artista, com PK composta.
5. **Integridade:** PK, FK, `NOT NULL`, `UNIQUE`, `CHECK`, índices.
6. **Dados:** `generate_series` para volume determinístico; 12.000 históricos.
7. **Consultas:** pergunta → caminho de JOINs → filtro → grupo → agregação → ordenação.
8. **Cuidados:** fan-out em N:N, `COUNT(DISTINCT)`, `HAVING` × `WHERE`, grão da consulta e cobertura total das especializações.
