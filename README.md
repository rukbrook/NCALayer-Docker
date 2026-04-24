# NCALayer Docker

Запускает NCALayer (казахская ЭЦП) в Docker-контейнере с графическим рабочим столом через VNC. При старте автоматически открывается Firefox с egov.kz.

## Требования

- Docker Desktop с поддержкой `linux/amd64` (на Apple Silicon — через Rosetta)
- VNC-клиент (например, встроенный Screen Sharing на macOS)
- Дистрибутив NCALayer для Linux скачанный с сайта pki.gov.kz

## Подготовка дистрибутива

1. Скачать архив NCALayer для Linux с сайта `pki.gov.kz` (раздел "Загрузки" → NCALayer → Linux)
2. Распаковать архив
3. Содержимое распакованного архива положить в папку `ncalayer-dist/`

При выходе новой версии NCALayer — заменить содержимое `ncalayer-dist/` и пересобрать:
```bash
docker compose down -v --rmi all
docker compose build
docker compose up -d
```

## Быстрый старт

```bash
docker compose up -d
```

Затем подключиться по VNC:
- Адрес: `localhost:5901`
- Пароль: `ncapass`

Firefox с egov.kz откроется автоматически (~30 сек после старта).

## Управление

```bash
# Запустить
docker compose up -d

# Остановить (данные сохраняются)
docker compose down

# Посмотреть логи
docker compose logs -f

# Полный сброс (удалить всё включая данные)
docker compose down -v --rmi all
```

## Пересборка после изменений

```bash
docker compose down
docker compose build
docker compose up -d
```

Пересборка без кеша (если что-то пошло не так):
```bash
docker compose down && docker compose build --no-cache && docker compose up -d
```

## Структура проекта

```
ncalayer-docker/
├── Dockerfile              # Образ: Ubuntu 22.04 + XFCE + VNC + Firefox + NCALayer
├── docker-compose.yml      # Сервис, порты, тома
├── entrypoint.sh           # Старт VNC, watchdog NCALayer, автооткрытие Firefox
├── install-ncalayer.exp    # Автоматическая установка NCALayer (expect-скрипт)
├── keys/                   # Папка для ключей ЭЦП (монтируется как /home/ncauser/keys)
└── ncalayer-dist/          # Содержимое архива с сайта pki.gov.kz
    ├── ncalayer.sh         # Дистрибутив NCALayer (самораспаковывающийся)
    └── additions/
        ├── cert/
        │   ├── root_rsa.cer    # Казахский корневой сертификат
        │   └── nca_rsa.cer     # Сертификат НУЦ РК
        └── jre8_ncalayer/      # Встроенный JRE 8 (amd64)
```

## Технические детали

| Параметр | Значение |
|---|---|
| Платформа | `linux/amd64` (Rosetta на Apple Silicon) |
| VNC порт | `5901` |
| VNC пароль | `ncapass` |
| Пользователь | `ncauser` / `ncapass` |
| NCALayer WebSocket | `localhost:13579` (внутри контейнера) |
| Разрешение | 1280x800 |

## Сертификаты

Казахские корневые сертификаты (root_rsa, nca_rsa) установлены:
- В системный CA-стор Ubuntu (`/usr/local/share/ca-certificates/`)
- В Firefox через `policies.json` (`/opt/firefox/distribution/policies.json`)

Firefox автоматически доверяет NCALayer WSS-соединению на `localhost:13579` — ручное принятие сертификата не требуется.

## Ключи ЭЦП

Положи файлы ключей в папку `keys/` — они будут доступны внутри контейнера по пути `/home/ncauser/keys` (только чтение).

## Данные NCALayer

Конфигурация NCALayer хранится в Docker-томе `ncalayer_data` (`/home/ncauser/.ncalayer`). При `docker compose down` данные сохраняются. При `docker compose down -v` — удаляются вместе со всем.

## Watchdog

NCALayer запускается автоматически при старте и перезапускается через 5 секунд если упал (например, после встроенного обновления).
