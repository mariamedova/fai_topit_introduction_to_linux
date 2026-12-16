# Артефакт 6.1. Доработка script_passport_v5.sh
- Скрипт script_passport_v5.sh создан на базе script_passport_v4.sh с сохранением архитектуры (сбор сырых данных в PASSPORT/raw/*.tmp, формирование отчёта, логирование) и функций check_privileges, check_tool, write_section, log_run, usage, die, cleanup.
- Добавлен сбор данных Docker:
- Проверка наличия команды docker (command -v docker). Если нет — пишется Docker не установлен..
- Проверка активности службы через systemctl is-active --quiet docker. Если остановлена — пишется Docker установлен, служба не запущена..

Если служба активна:

- версии клиента и сервера (docker version --format '{{.Client.Version}}' / '{{.Server.Version}}');
- список образов (docker images --format '{{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}');
- список запущенных контейнеров (docker ps --format '{{.ID}}\t{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'), либо Запущенных контейнеров нет..

В логах и заголовке отчёта версия формата изменена на v5; добавлен вывод write_section "DOCKER" "$RAW_DIR/docker.tmp".

# Артефакт 6.2. Отчёт при работающем Docker с запущенными контейнерами
```
--- DOCKER ---
--- Версии Docker ---
Клиент: 29.10.2
Сервер: 29.10.2

--- Образы ---
| Репозиторий | Тег | ID | Размер |
|---|---|---|---|
| my-ubuntu | 1.0 | 530bdf18cf60 | 121MB |
| nginx | latest | de707b1306d4 | 255MB |
| mysql | 8.0 | 7dcddc01f13b | 1.1GB |
| hello-world | latest | 8c1bdbe92e92 | 25.9kB |
| wordpress | 6.8-php8.3-apache | 30bff39330d1 | 1.06GB |
| ubuntu | latest | a8417def3fc3 | 163MB |

--- Запущенные контейнеры ---
| ID | Имя | Образ | Статус | Порты |
|---|---|---|---|---|
| 9d2dabc29240 | wp_web | wordpress:6.8-php8.3-apache | Up 22 minutes | 0.0.0.0:8080->80/tcp, [::]:8080->80/tcp |
| c64e8e746659 | wp_db | mysql:8.0 | Up 22 minutes | 3306/tcp, 33060/tcp |
Артефакт 6.3. Проверка при остановленной службе Docker
text
# systemctl stop docker docker.socket
# sudo ./script_passport_v5.sh
# grep -A 5 "DOCKER" PASSPORT/inventory.txt
--- DOCKER ---
Docker установлен, служба не запущена.

==========================================
Отчёт сформирован: Mon Dec 14 20:03:29 MSK 2026
==========================================
Скрипт отработал без ошибок и завершился с нулевым кодом.
```
# Артефакт 6.4. Проверка запуска без прав root и при отсутствии Docker
Без прав root (после сброса кеша sudo -k):

```
$ sudo -k
$ ./script_passport_v5.sh
ОШИБКА: Скрипт требует прав root или рабочего sudo. Запустите через sudo.
Код возврата: 1
```

Если команда docker не найдена:
```
--- DOCKER ---
Docker не установлен.
Скрипт продолжает работу и завершается с нулевым кодом.
```
