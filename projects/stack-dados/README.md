# Stack de dados: Postgres + Grafana com Docker Compose

Exercício do estudo 10.3 (Docker Compose, stacks de dados). Sobe com um comando um PostgreSQL persistente e um Grafana que já vem conectado a ele e já traz um painel de **ciclos por hora**.

## O que tem aqui

| Arquivo | Para quê |
| --- | --- |
| `compose.yaml` | Serviços `db` (postgres:17, com healthcheck) e `grafana`; volumes e rede com nome fixo |
| `.env.example` | Modelo das credenciais. Copie para `.env`, que fica fora do Git |
| `grafana/provisioning/datasources/postgres.yaml` | Datasource "Producao" (`uid: producao`), apontando para `db:5432` |
| `grafana/provisioning/dashboards/` | Painel "Ciclos por hora", provisionado junto com o datasource |
| `exercicio.sh` | Roteiro: sobe a stack, gera ciclos simulados, testa a persistência, faz o `pg_dump` e mostra a versão do Grafana |

## Como rodar (Debian com Docker Engine + plugin Compose)

```bash
cp .env.example .env        # troque as senhas; o .env nunca vai para o Git
bash exercicio.sh
```

Depois abra `http://localhost:3000/d/ciclos-hora` (usuário `admin`). Para derrubar sem perder dados: `docker compose down`. O `-v` apaga os volumes `pgdata` e `grafana-data`.

## Diferenças em relação à nota do vault

- **Bloco `networks:` no topo.** A nota usa `networks: [dados]` nos serviços, mas não declara a rede. Sem a declaração, o `docker compose config` falha com `service "grafana" refers to undefined network dados`.
- **Painel provisionado.** O datasource ganhou `uid: producao` para o painel `ciclos.json` apontar para ele. Na nota, o painel era montado à mão.
- **`--wait` no `up`.** O roteiro espera o healthcheck antes de rodar o `psql`.
- **Grafana com versão fixa.** A nota deixava `grafana/grafana` sem tag, como exceção. Aqui a imagem está fixada em `13.3.0`, a versão que a imagem sem tag entregava em 14/12/2026 (mesmo digest).
- **`deleteDatasources` no provisionamento.** Ver o problema 2 abaixo.

## Resultado (VM Debian 13, Docker Engine + Compose v5.6.1, 14/12/2026)

| Verificação | Resultado |
| --- | --- |
| `db` saudável e `grafana` no ar | ok, sem reinícios |
| Ciclos simulados (6 h, duas máquinas) | 45 ciclos/h na CX8290 e 30 ciclos/h na CX9240 |
| Persistência (`down` + `up`) | 477 linhas antes e depois |
| Backup `pg_dump` | `bkp.sql` com cerca de 20 KB e a tabela `ciclos` |
| Datasource e painel provisionados | "Producao" e "Ciclos por hora" presentes |
| Consulta do painel por `/api/ds/query` | 2 séries (CX8290, CX9240) em 7 buckets de 1 h |
| Grafana fixado | `grafana/grafana:13.3.0` sobe com o mesmo digest da imagem sem tag |

### Problemas encontrados

1. **O `random()` no INSERT saiu uma vez por máquina, não uma vez por linha.** O planejador do Postgres levou o filtro `WHERE random() < ...` para o `unnest` (2 linhas), antes do produto cartesiano com o `generate_series`. Resultado: uma máquina recebeu todas as linhas e a outra nenhuma. Para dados de teste reproduzíveis, o roteiro passou a usar um padrão fixo (`n % 4`, `n % 2`).
2. **O Grafana entrou em loop de reinício ("data source not found").** O volume `grafana-data` do lab de 30/10 já tinha o datasource "Producao" sem `uid`. Ao receber o mesmo nome com `uid: producao`, a provisão falhou e o processo caiu. A correção é o `deleteDatasources` antes do `datasources`, que apaga o antigo e recria.
3. **O Grafana ainda subindo derrubou o `curl`** (código 56) logo depois do `up`. O roteiro agora usa `--retry`.

Os erros `provisioning/plugins` e `provisioning/alerting: no such file or directory` no log são inofensivos: são pastas opcionais que este exercício não usa.

**Fica para depois:** a ponte com a TF6420 (passo 8 da nota), que depende do TwinCAT, a variante com MySQL e o backup por cópia de volume.
