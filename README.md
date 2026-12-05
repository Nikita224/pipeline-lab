# ДЗ № 3. Сквозной пайплайн CI/CD

[Задания лабораторной](https://github.com/vladoky/pipeline-lab-students)

## Занятие 1

| Шаг | Результат | Подтверждение |
|---|---|---|
| 0 | Создан отдельный репозиторий `pipeline-lab` | [Первый пуш](evidence/lesson1-repository.png) |
| 1 | `ruff` и три теста `pytest` прошли на сервере | [Вывод команд](evidence/lesson1-local.txt) |
| 2 | На GitHub прошла джоба `lint-test` | [Скриншот](evidence/lesson1-lint.png), [прогон](https://github.com/Nikita224/pipeline-lab/actions/runs/47540442389) |
| 3–4 | Образ на Python 3.8 не прошёл Trivy: 9 CRITICAL. Образ на Python 3.12 прошёл проверку CRITICAL | [До](evidence/lesson1-trivy-before.png), [после](evidence/lesson1-trivy-after.png) |
| 5 | Образ опубликован в GHCR с тегами `sha-…` и `latest` | [Скриншот](evidence/lesson1-ghcr.png), [пакет](https://github.com/Nikita224/pipeline-lab/pkgs/container/pipeline-lab) |

Локальный прогон находит ошибки до коммита, а CI проверяет зафиксированную версию в отдельном окружении.

JCR отвечает на проверку готовности. Первичная настройка для скачивания через JCR и деплоя из него ещё не завершена. [Проверка готовности](evidence/release-runs.txt)

## Занятие 2

| № | Результат | Подтверждение |
|---|---|---|
| 1 | Кэш pip по `app/requirements-dev.txt`, кэш слоёв BuildKit. Джоба `docker` заняла 66 и 45 с, шаг сборки — 18 и 6 с | [Замеры](evidence/task01-cache.txt), [первый прогон](evidence/task01-cache-cold.png), [второй прогон](evidence/task01-cache-warm.png), [workflow](.github/workflows/ci.yml) |
| 2 | `docker/metadata-action` создаёт SHA- и semver-теги. Тег ветки `main` обновляет `latest`. При прямом скачивании из GHCR образ `0.1.0` вернул версию `0.1.0` | [Теги](evidence/task02-ghcr-tags.png), [workflow](.github/workflows/ci.yml) |
| 3 | Trivy проверяет CRITICAL и HIGH. После обновления OpenSSL и zstd скан с `ignore-unfixed` показал 0 находок с доступным исправлением | [До правки](evidence/task03-high.png), [вывод и версии пакетов](evidence/task03-trivy.txt), [Dockerfile](app/Dockerfile) |
| 4 | Исправлены отступ YAML, имя образа и вход в GHCR. Временный workflow удалён после зелёного прогона | [Скриншот](evidence/task04-fixed.png), [история прогонов](evidence/task04-runs.txt) |
| 5 | Smoke запускает опубликованный образ и проверяет `/health` и версию. При HTTP 500 шаг завершился с ошибкой | [Скрипт](scripts/smoke.sh), [зелёный прогон](evidence/task05-smoke-ok.png), [отказ](evidence/task05-smoke-fail.png) |
| 6 | Подготовлены скрипт promotion и Compose-файл для release-репозитория. Прогон через JCR ожидает первичной настройки реестра | [`promote.sh`](scripts/promote.sh), [Compose](docker-compose.deploy.yml) |
| 7 | При прямой загрузке из GHCR развёрнута `1.0.1`, затем выполнен откат к `1.0.0` за 11 с | [Ответы приложения и замеры](evidence/release-ghcr-check.txt) |
| 8 | `main` и теги `v0.1.0`, `v1.0.0`, `v1.0.1` прошли CI и smoke. Проверка полного пути через release-репозиторий JCR ещё не выполнена | [Ветка main](evidence/task08-main.png), [тег](evidence/task08-tag.png), [прогоны](evidence/release-runs.txt) |

### Задание 1. Кэш

При повторной сборке BuildKit взял неизменившиеся слои из кэша. В GHCR отправляется образ, который уже собран и проверен Trivy.

### Задание 3. Trivy

Из 54 записей HIGH у 46 статус `affected`, у одной `fix_deferred`. На момент проверки для них не было доступной исправленной версии в используемом дистрибутиве. Из пакетов с исправлением обновлены `libssl3t64`, `openssl`, `openssl-provider-legacy` до `3.5.10-1~deb13u1` и `libzstd1` до `1.5.7+dfsg-1+deb13u1`. Индивидуальных исключений в [`.trivyignore`](.trivyignore) нет.

### Задание 4. Исправления

1. Лишний отступ перед `- run: ruff check app` → шаг выровнен с остальными.
2. Заглавные буквы в имени образа → имя приведено к нижнему регистру.
3. Публикация без авторизации → перед загрузкой добавлен `docker/login-action`.

### Задания 6–7. Promotion и откат

Promotion переносит уже проверенный образ из staging в release. При прямой публикации в release этап проверки staging пропускается.

Откат переключает готовый образ и на проверке занял 11 с. Новый выпуск требует сборки, сканирования и публикации. Пересборка во время отката зависит от доступности исходников и зависимостей. Тег `latest` меняется при новых публикациях, поэтому для отката использован номер выпуска.
