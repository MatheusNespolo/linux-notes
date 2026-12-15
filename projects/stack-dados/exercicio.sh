#!/usr/bin/env bash
# Exercício 10.3: sobe a stack, gera ciclos simulados, testa persistência,
# faz backup com pg_dump e mostra a versão do Grafana para fixar a tag.
# Rodar dentro de projects/stack-dados, com o .env já criado (cp .env.example .env).
set -euo pipefail
cd "$(dirname "$0")"

[ -f .env ] || { echo "Falta o .env: cp .env.example .env e troque as senhas."; exit 1; }
set -a; . ./.env; set +a   # carrega as variáveis sem imprimir nada
PSQL=(docker compose exec -T db psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -tA)

echo "== 1. Subindo a stack"
docker compose up -d --wait
docker compose ps

echo "== 2. Tabela e ciclos simulados (últimas 6 h, duas máquinas)"
"${PSQL[@]}" -c "CREATE TABLE IF NOT EXISTS ciclos (ts timestamptz DEFAULT now(), maquina text, contagem int);"
"${PSQL[@]}" -c "INSERT INTO ciclos (ts, maquina, contagem)
  SELECT now() - make_interval(mins => n), m, n
  FROM generate_series(1, 360) AS n, unnest(ARRAY['CX8290','CX9240']) AS m
  WHERE ((m = 'CX8290' AND n % 4 <> 0) OR (m = 'CX9240' AND n % 2 = 0))
    AND NOT EXISTS (SELECT 1 FROM ciclos WHERE ts > now() - interval '6 hours');"
# Padrão fixo (45 e 30 ciclos/h) em vez de random(): o planejador empurrou o
# filtro para o unnest (2 linhas), então o random() saiu uma vez por máquina,
# não uma vez por linha, e uma máquina inteira ficou sem dados.
ANTES=$("${PSQL[@]}" -c "SELECT count(*) FROM ciclos;")
echo "Linhas em ciclos: $ANTES"
"${PSQL[@]}" -c "SELECT date_trunc('hour', ts) AS hora, maquina, count(*) FROM ciclos
  WHERE ts > now() - interval '6 hours' GROUP BY 1, 2 ORDER BY 1, 2;"

echo "== 3. Persistência: down + up"
docker compose down
docker compose up -d --wait
DEPOIS=$("${PSQL[@]}" -c "SELECT count(*) FROM ciclos;")
echo "Antes: $ANTES | depois: $DEPOIS"
[ "$ANTES" = "$DEPOIS" ] && echo "OK: os dados sobreviveram ao down/up" || echo "FALHOU: contagem mudou"

echo "== 4. Backup lógico com pg_dump"
docker compose exec -T db pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB" > bkp.sql
echo "bkp.sql: $(wc -c < bkp.sql) bytes, $(grep -c '^CREATE TABLE' bkp.sql) CREATE TABLE"

echo "== 5. Versão do Grafana (para fixar no compose.yaml)"
curl -s --retry 15 --retry-all-errors --retry-delay 2 http://localhost:3000/api/health; echo
docker image inspect --format "{{index .RepoDigests 0}}" "$(docker compose images -q grafana)"

echo "== 6. Datasource e painel provisionados"
curl -s -u "admin:$GF_ADMIN_PASSWORD" http://localhost:3000/api/datasources/uid/producao | grep -o '"name":"[^"]*"' | head -1
curl -s -u "admin:$GF_ADMIN_PASSWORD" "http://localhost:3000/api/search?query=Ciclos" | grep -o '"title":"[^"]*"'

echo
echo "Pronto. Abra http://localhost:3000/d/ciclos-hora no navegador da VM."
echo "Para derrubar sem apagar dados: docker compose down  (NÃO use -v)."
