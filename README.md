# Plataforma de Streaming — Projeto de Banco de Dados

Trabalho 2 de Banco de Dados 1 — modelo relacional e script SQL para PostgreSQL.

**Integrantes:** Isadora Martins, Pedro Sperandio, Vitor Amâncio e Pablo Santos

---

## 1. Sobre o projeto

O projeto modela uma plataforma de streaming de filmes e séries. O banco controla:

- planos comerciais e assinantes;
- perfis de uso por assinante;
- pagamentos por cartão e por PIX;
- catálogo de filmes e séries, gêneros e artistas;
- histórico de reprodução por perfil e dispositivo.

O objetivo é permitir consultas de negócio como:

1. quais gêneros concentram mais horas assistidas;
2. quais filmes são mais concluídos pelos planos Premium/Família;
3. como evolui o faturamento mensal no cartão (à vista × parcelado);
4. quais artistas têm mais audiência em séries em andamento;
5. como os usuários que pagam por PIX consomem por dispositivo.

---

## 2. Arquivos do projeto

| Arquivo | Descrição |
|---|---|
| `projeto_streaming.sql` | Script único com DDL, DML e as 5 consultas finais |
| `projeto_streaming.dbm` | Modelo do pgModeler com 14 tabelas, chaves e relacionamentos |
| `diagrama_relacional.png` | Diagrama em alta resolução com fundo branco |
| `diagrama_relacional_fundo_preto.png` | Versão do diagrama com fundo preto, para slides/vídeo |
| `GUIA_APRESENTACAO.md` | Roteiro de estudo e divisão da apresentação |
| `consultas_didaticas.sql` | Versões intermediárias das consultas para demonstrar o raciocínio |
| `testar.sh` | Sobe o PostgreSQL 16 em Docker, executa o SQL e mostra as consultas |

---

## 3. Modelo relacional

### 3.1 Módulos

| Módulo | Tabelas |
|---|---|
| Contas | `plano`, `usuario`, `perfil` |
| Financeiro | `pagamento`, `pagamento_cartao`, `pagamento_pix` |
| Catálogo | `conteudo`, `filme`, `serie`, `genero`, `conteudo_genero`, `artista`, `conteudo_artista` |
| Consumo | `historico_reproducao` |

**Total: 14 tabelas interconectadas.**

### 3.2 Especializações (Tabela por Subtipo)

1. `pagamento` → `pagamento_cartao` / `pagamento_pix`
2. `conteudo` → `filme` / `serie`

A chave primária do subtipo é também chave estrangeira da superclasse. Isso garante a relação **1:1**: cada pagamento/conteúdo tem no máximo um complemento de subtipo.

### 3.3 Relacionamentos N:N

1. `conteudo` ↔ `genero`, por `conteudo_genero`
2. `conteudo` ↔ `artista`, por `conteudo_artista`

As tabelas associativas usam chave primária composta, o que impede pares/triplas duplicadas. Em `conteudo_artista`, a coluna `funcao` faz parte da PK porque o mesmo artista pode ter mais de uma função no mesmo conteúdo.

### 3.4 Principais cardinalidades

| Relacionamento | Cardinalidade |
|---|---|
| `plano` → `usuario` | 1:N |
| `usuario` → `perfil` | 1:N |
| `usuario` → `pagamento` | 1:N |
| `perfil` → `historico_reproducao` | 1:N |
| `conteudo` → `historico_reproducao` | 1:N |
| `pagamento` → `pagamento_cartao` / `pagamento_pix` | 1:1 |
| `conteudo` → `filme` / `serie` | 1:1 |
| `conteudo` ↔ `genero` | N:N |
| `conteudo` ↔ `artista` | N:N |

---

## 4. Volumetria

| Tabela | Registros |
|---|---:|
| `plano` | 10 |
| `usuario` | 1.500 |
| `perfil` | 2.500 |
| `pagamento` | 3.000 |
| `pagamento_cartao` | 1.800 |
| `pagamento_pix` | 1.200 |
| `conteudo` | 1.200 |
| `filme` | 800 |
| `serie` | 400 |
| `genero` | 15 |
| `conteudo_genero` | 2.400 |
| `artista` | 100 |
| `conteudo_artista` | 3.000 |
| `historico_reproducao` | 12.000 |

Requisitos atendidos:

- 1 tabela com 10.000+ registros: `historico_reproducao`;
- 3 outras tabelas com 1.000+ registros: `usuario`, `perfil`, `pagamento` e `conteudo`;
- todas as tabelas com pelo menos 10 registros.

---

## 5. Como executar

Pré-requisito: PostgreSQL 16 ou superior.

### Opção rápida com Docker

Na pasta do projeto:

```bash
chmod +x testar.sh   # só se necessário
./testar.sh
```

O script:

- sobe um container PostgreSQL 16 na porta `55433`;
- executa o `projeto_streaming.sql`;
- mostra a contagem das 14 tabelas;
- executa e exibe as 5 consultas finais;
- deixa o banco rodando para você testar no `psql`.

O script pede a senha do `sudo` caso o usuário não tenha acesso direto ao Docker.

Para abrir o banco depois:

```bash
PGPASSWORD=postgres psql -h 127.0.0.1 -p 55433 -U postgres -d streaming_db
```

Para remover o container:

```bash
./testar.sh --clean
```

Se a porta `55433` estiver ocupada:

```bash
PGPORT=55434 ./testar.sh
```

### Execução manual

```bash
# criar o banco
createdb streaming_db

# executar o script completo
psql -d streaming_db -v ON_ERROR_STOP=1 -f projeto_streaming.sql
```

Se o PostgreSQL estiver em outro host/usuário:

```bash
psql -h localhost -U postgres -d streaming_db \
  -v ON_ERROR_STOP=1 -f projeto_streaming.sql
```

O script:

- cria as 14 tabelas;
- insere todos os dados;
- executa as 5 consultas finais.

> O script não cria o banco `streaming_db`; ele precisa existir antes da execução.

---

## 6. Consultas

| # | Consulta | Tabelas principais | Técnicas |
|---|---|---|---|
| 1 | Gêneros mais assistidos (horas) | `genero`, `conteudo_genero`, `conteudo`, `historico_reproducao` | `SUM`, `ROUND`, `COUNT`, `GROUP BY`, `ORDER BY` |
| 2 | Filmes mais concluídos em planos Premium/Família | `plano`, `usuario`, `perfil`, `historico_reproducao`, `conteudo`, `filme` | `ILIKE`, `COUNT`, `AVG`, `HAVING`, `ORDER BY` |
| 3 | Faturamento mensal no cartão | `plano`, `usuario`, `pagamento`, `pagamento_cartao` | `DATE_TRUNC`, `TO_CHAR`, `CASE`, `SUM`, `COUNT` |
| 4 | Top 15 artistas em séries em andamento | `artista`, `conteudo_artista`, `conteudo`, `serie`, `historico_reproducao` | `UPPER`, `COUNT(DISTINCT)`, `ORDER BY`, `LIMIT` |
| 5 | Consumo por dispositivo de usuários PIX | `usuario`, `pagamento`, `pagamento_pix`, `perfil`, `historico_reproducao` | CTE, `COALESCE`, `AVG`, `MIN`, `MAX`, `EXTRACT` |

Todas usam alias de tabelas e colunas, pelo menos quatro tabelas com `JOIN` e `ORDER BY`.

---

## 7. Validação

O script foi executado com:

```bash
psql -v ON_ERROR_STOP=1 -f projeto_streaming.sql
```

Resultado: **exit code 0, sem erros**, em PostgreSQL 16.16.

As 5 consultas retornaram linhas:

| Consulta | Linhas |
|---|---:|
| 1 | 15 |
| 2 | 25 |
| 3 | 262 |
| 4 | 15 |
| 5 | 10 |

Também foram verificados:

- todas as 14 tabelas com a volumetria prevista;
- 1.200 conteúdos com histórico;
- 2.400 pares conteúdo-gênero sem duplicidade;
- 3.000 vínculos conteúdo-artista sem triplas duplicadas;
- todos os pagamentos e conteúdos com subtipo correspondente;
- 100 artistas com nomes únicos e 1.200 títulos únicos.

Os dados foram gerados com uma semente fixa (`setseed`), portanto a carga é reproduzível. A distribuição é ponderada para que as consultas tenham resultados realistas e diferentes entre si — por exemplo, Drama/Ação/Comédia aparecem mais no catálogo e 240 conteúdos concentram parte maior da audiência.

---

## 8. Modelo pgModeler

O arquivo `projeto_streaming.dbm` contém:

- 14 tabelas;
- chaves primárias e estrangeiras;
- restrições `UNIQUE`, `CHECK` e `NOT NULL`;
- índices;
- 13 relacionamentos.

O modelo foi gerado por engenharia reversa a partir do PostgreSQL 16 e validado no pgModeler 1.2.3 e no pgModeler 2.0. O diagrama `diagrama_relacional.png` foi exportado do `.dbm` em alta resolução.

---

## 9. Decisões e limitações

- **Especialização por subtipo:** evita colunas nulas e mantém as regras de cada tipo de pagamento/conteúdo.
- **Cobertura total:** o banco garante “no máximo um” subtipo por superclasse; a carga garante que todo pagamento/conteúdo tenha seu subtipo. Em produção, isso poderia ser reforçado com trigger/procedure.
- **Histórico por perfil:** o consumo é registrado no perfil, não diretamente no usuário, porque uma conta pode ter vários perfis.
- **N:N com PK composta:** impede duplicidade sem precisar de uma chave surrogate.
- **`ON DELETE CASCADE`:** simplifica o protótipo; em produção, deve-se avaliar auditoria e políticas de retenção.
- **Limitações do escopo:** não há tabela de episódios, não há cronograma de parcelas e não há controle de franquias/planos promocionais.
- **Dados sintéticos:** servem para demonstrar o modelo e as consultas, não representam uma base real.

---

## 10. Apresentação

O roteiro completo está em `GUIA_APRESENTACAO.md`, com:

- explicação do modelo e das escolhas de projeto;
- divisão do vídeo de 25–30 minutos entre os integrantes;
- perguntas prováveis do professor;
- comandos para demonstrar o script no `psql`;
- checklist de entrega.

O vídeo de apresentação é entregue separadamente, conforme o enunciado.
