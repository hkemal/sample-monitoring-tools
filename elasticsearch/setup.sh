#!/usr/bin/env bash
# Tekrar çalıştırmak güvenlidir; ayarları .env'deki değerlerle günceller.
set -euo pipefail

es() { # es METHOD PATH JSON
  curl -sS --fail-with-body -o /dev/stderr -u "elastic:$ELASTIC_PASSWORD" \
    -H 'Content-Type: application/json' -X "$1" "http://elasticsearch:9200$2" -d "$3"
  echo " <- $1 $2" >&2
}

es POST /_security/user/kibana_system/_password "{\"password\":\"$KIBANA_SYSTEM_PASSWORD\"}"

# Logstash: sadece log yazabilir
es PUT /_security/role/logstash_writer '{
  "cluster": ["monitor"],
  "indices": [{"names": ["logs-*-*"], "privileges": ["auto_configure", "create_doc"]}]
}'
es PUT /_security/user/logstash_writer \
  "{\"password\":\"$LOGSTASH_WRITER_PASSWORD\",\"roles\":[\"logstash_writer\"]}"

# Grafana: sadece log okuyabilir
es PUT /_security/role/grafana_reader '{
  "cluster": ["monitor"],
  "indices": [{"names": ["logs-*-*"], "privileges": ["read", "view_index_metadata"]}]
}'
es PUT /_security/user/grafana_reader \
  "{\"password\":\"$GRAFANA_READER_PASSWORD\",\"roles\":[\"grafana_reader\"]}"

# Saklama süresi: Elasticsearch'ün hazır "logs" şablonu logs@custom'ı içine alır
es PUT /_ilm/policy/logs-retention "{
  \"policy\": {\"phases\": {
    \"hot\": {\"actions\": {\"rollover\": {\"max_age\": \"1d\", \"max_primary_shard_size\": \"25gb\"}}},
    \"delete\": {\"min_age\": \"${LOG_RETENTION_DAYS}d\", \"actions\": {\"delete\": {}}}
  }}
}"
es PUT /_component_template/logs@custom '{
  "template": {"settings": {"index.lifecycle.name": "logs-retention", "index.number_of_replicas": 0}}
}'
echo "es-setup tamam" >&2
