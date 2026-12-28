# sample-monitoring-tools

Docker Compose ile çalışan izleme şablonu.

```
Loglar:    Filebeat -> Logstash -> Elasticsearch -> Kibana
Metrikler: node-exporter -> Prometheus -> Grafana
```

## Kurulum

```bash
cp .env.example .env      # şifreleri ve portları düzenle
docker compose up -d
docker compose ps
```

| Arayüz     | Varsayılan adres      | Kullanıcı                          |
|------------|-----------------------|------------------------------------|
| Kibana     | http://localhost:5601 | `elastic` / `ELASTIC_PASSWORD`     |
| Grafana    | http://localhost:3000 | `GRAFANA_ADMIN_USER` / `..._PASSWORD` |
| Prometheus | http://localhost:9090 | giriş yok                          |

Linux'ta Elasticsearch için gerekli: `sudo sysctl -w vm.max_map_count=1048576`

## Ne nereden değişir?

| İş                              | Dosya |
|---------------------------------|-------|
| Şifre, port, sürüm, bellek, saklama süresi | `.env` |
| İzlenecek sunucu eklemek        | `prometheus/targets/nodes.yml` |
| Alarm kuralı                    | `prometheus/rules/` |
| Log ayrıştırma                  | `logstash/pipeline/main.conf` |
| Log kaynağı                     | `filebeat/filebeat.yml` |
| Dashboard                       | `grafana/dashboards/*.json` |

**Dosyadan log:** `APP_LOG_PATH` klasöründeki `*.log` dosyaları okunur.

**Container logu:** sadece bu label'ı taşıyan ve `json-file` log sürücüsü kullanan
container'lar okunur (Filebeat `local` sürücüsünü okuyamaz):

```yaml
labels:
  co.elastic.logs/enabled: "true"
logging:
  driver: json-file
  options: { max-size: 10m, max-file: "3" }
```

Loglar `logs-app-default` data stream'ine yazılır.

## Demo verisi

`docker-compose.demo.yml` kendi kendine veri üreten iki servis ekler: `demo-app` (metrik) ve
`demo-logs` (log). Birbirlerinden bağımsızdırlar, metrikteki bir hatanın logu bulunmaz.

- **Açmak:** `.env` içindeki `COMPOSE_PATH_SEPARATOR` ve `COMPOSE_FILE` satırlarını aç, `docker compose up -d`
- **Görmek:** Grafana'da "Demo Uygulama" dashboard'u
- **Kapatmak:** iki satırı kapat, `docker compose up -d --remove-orphans`

## Gerçek kurulumdan önce

- `.env` içindeki bütün örnek şifreleri değiştir. `ELASTIC_PASSWORD` ve
  `GRAFANA_ADMIN_PASSWORD` yalnızca ilk açılışta geçerlidir; sonradan arayüzden değiştirilir.
- Servisler dışarı açılacaksa (`BIND_ADDRESS`) önüne TLS koy. Prometheus'ta giriş ekranı yoktur.
- Elasticsearch tek node çalışır, yedeği yoktur.
- Alarm kuralları Prometheus'ta görünür ama bildirim göndermez; bunun için Alertmanager eklenmeli.
- Filebeat, container'ları bulmak için Docker soketine erişir ve root çalışır.
