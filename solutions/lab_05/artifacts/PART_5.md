# Блок А. Запуск с параметрами в командной строке
## Артефакт 5А.1. Скачивание образов, сеть и каталоги
```
# docker pull mysql:8.0
# docker pull wordpress:6.8-php8.3-apache
# docker network create wp_net
# mkdir -p /wp/db_data
# mkdir -p /wp/wp_data
# ls -ld /wp /wp/db_data /wp/wp_data
drwxr-xr-x 4 root root 4096 дек 14 17:42 /wp
drwxr-xr-x 2 root root 4096 дек 14 17:42 /wp/db_data
drwxr-xr-x 2 root root 4096 дек 14 17:42 /wp/wp_data
Артефакт 5А.2. Команды запуска wp_db и wp_web с пояснением ключей
bash
docker run -d --name wp_db \
  --network wp_net \
  -v /wp/db_data:/var/lib/mysql \
  -e MYSQL_ROOT_PASSWORD=rootpass \
  -e MYSQL_DATABASE=wordpress \
  -e MYSQL_USER=wpuser \
  -e MYSQL_PASSWORD=wppass \
  mysql:8.0

docker run -d --name wp_web \
  --network wp_net \
  -p 8080:80 \
  -v /wp/wp_data:/var/www/html/wp-content \
  -e WORDPRESS_DB_HOST=wp_db \
  -e WORDPRESS_DB_NAME=wordpress \
  -e WORDPRESS_DB_USER=wpuser \
  -e WORDPRESS_DB_PASSWORD=wppass \
  wordpress:6.8-php8.3-apache
```
Пояснение ключей:
- -d — запуск в фоне (detached).
- --name — имя контейнера.
- --ne
- -v /wp/db_data:/var/lib/mysql — bind mount каталога хоста для данных MySQL.
- -v /wp/wp_data:/var/www/html/wp-content — bind mount каталога для контента WordPress (wp-content).
- -p 8080:80 — публикация порта 80 контейнера на порт 8080 хоста (слева хост, справа контейнер).
- -e ИМЯ=значение — передача переменных окружения (MYSQL_* для MySQL; WORDPRESS_DB_* для WordPress, где WORDPRESS_DB_HOST=wp_db — имя контейнера БД в сети wp_net).

mysql:8.0, wordpress:6.8-php8.3-apache — конкретные теги образов.

## Артефакт 5А.3. Проверка работы контейнеров, БД и ответа сайта
```
# docker ps
CONTAINER ID   IMAGE                          COMMAND                  CREATED         STATUS         PORTS                                       NAMES
0f1ff4e48034   wordpress:6.8-php8.3-apache    "docker-entrypoint.s…"   About a minute ago Up About a minute 0.0.0.0:8080->80/tcp, [::]:8080->80/tcp wp_web
c68a95978571   mysql:8.0                      "docker-entrypoint.s…"   10 minutes ago Up 10 minutes 3306/tcp, 33060/tcp                          wp_db

# docker exec wp_web getent hosts wp_db
172.18.0.2      wp_db

# docker exec wp_web php -r '$c=@mysqli_connect("wp_db","wpuser","wppass","wordpress"); echo $c ? "DB OK" : "DB FAIL: ".mysqli_connect_error();'
DB OK

# curl -I http://localhost:8080
HTTP/1.1 302 Found
Date: Mon, 14 Dec 2026 15:07:34 GMT
Server: Apache/2.4.65 (Debian)
X-Powered-By: PHP/8.3.28
Location: http://127.0.0.1:8080/wp-admin/install.php
Content-Type: text/html; charset=UTF-8
```
ПЕРВОНАЧАЛЬНАЯ НАСТРОЙКА WORDPRESS ВЫПОЛНЕНА В БРАУЗЕРЕ (САЙТ ОТКРЫТ ПО http://127.0.0.1:8080), СОЗДАНА ЗАПИСЬ «Привет, мир!» (И ДОПОЛНИТЕЛЬНЫЙ ПОСТ).

Страница первоначальной установки WordPress (название сайта Lab 5, пользователь admin).

<img width="838" height="871" alt="Снимок экрана 2026-12-14 184706" src="https://github.com/user-attachments/assets/135af8ed-b758-4922-a832-3b4286c47f7b" />

Страница админки/сайта с созданной записью (пост).

<img width="500" height="142" alt="Снимок экрана 2026-12-14 184940" src="https://github.com/user-attachments/assets/206a53dd-28ef-4991-88bf-b284bd9e3ca0" />




## Артефакт 5А.4. Статистика ресурсов контейнеров (Блок А)
```
# docker stats --no-stream
CONTAINER ID   NAME      CPU %     MEM USAGE / LIMIT     MEM %     NET I/O         BLOCK I/O     PIDS
... (при необходимости можно приложить скриншот из Части 5А; в Блоке Б показано аналогичное)
```

# Блок Б. Пересоздание с ограничениями и env-файлами
## Артефакт 5Б.1. Удаление контейнеров и создание env-файлов с правами 600
```
# docker rm -f wp_db wp_web
wp_db
wp_web

# cat /root/my_ubuntu_build/db.env
MYSQL_ROOT_PASSWORD=rootpass
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser
MYSQL_PASSWORD=wppass

# cat /root/my_ubuntu_build/wp.env
WORDPRESS_DB_HOST=wp_db
WORDPRESS_DB_NAME=wordpress
WORDPRESS_DB_USER=wpuser
WORDPRESS_DB_PASSWORD=wppass

# chmod 600 /root/my_ubuntu_build/db.env /root/my_ubuntu_build/wp.env
# ls -l /root/my_ubuntu_build/db.env /root/my_ubuntu_build/wp.env
-rw------- 1 root root  94 дек 14 19:30 /root/my_ubuntu_build/db.env
-rw------- 1 root root 106 дек 14 19:30 /root/my_ubuntu_build/wp.env
Артефакт 5Б.2. Запуск контейнеров с --env-file и ограничениями 512m / 0.5 CPU
bash
docker run -d --name wp_db \
  --network wp_net \
  -v /wp/db_data:/var/lib/mysql \
  --env-file /root/my_ubuntu_build/db.env \
  --memory=512m --cpus=0.5 \
  mysql:8.0

docker run -d --name wp_web \
  --network wp_net \
  -p 8080:80 \
  -v /wp/wp_data:/var/www/html/wp-content \
  --env-file /root/my_ubuntu_build/wp.env \
  --memory=512m --cpus=0.5 \
  wordpress:6.8-php8.3-apache

# docker ps
CONTAINER ID   IMAGE                          COMMAND                  CREATED         STATUS         PORTS                                       NAMES
9d2dabc29240   wordpress:6.8-php8.3-apache    "docker-entrypoint.s…"   4 minutes ago   Up 4 minutes   0.0.0.0:8080->80/tcp, [::]:8080->80/tcp      wp_web
c64e8e746659   mysql:8.0                      "docker-entrypoint.s…"   5 minutes ago   Up 5 minutes   3306/tcp, 33060/tcp                          wp_db
Артефакт 5Б.3. Проверка сайта, лимитов и отсутствия OOM после пересоздания
text
# curl -I http://localhost:8080
HTTP/1.1 200 OK
Date: Mon, 14 Dec 2026 16:39:48 GMT
Server: Apache/2.4.65 (Debian)
X-Powered-By: PHP/8.3.28
Link: <http://127.0.0.1:8080/index.php?rest_route=/>; rel="https://api.w.org/"
Content-Type: text/html; charset=UTF-8

# docker stats --no-stream
CONTAINER ID   NAME      CPU %     MEM USAGE / LIMIT     MEM %     NET I/O         BLOCK I/O     PIDS
9d2dabc29240   wp_web    0.08%     108MiB / 512MiB       21.10%    74.2kB / 40.2kB 132MB / 68.3MB 7
c64e8e746659   wp_db     3.89%     384.4MiB / 512MiB     75.07%    47.4kB / 70kB   89.7MB / 20.5MB 38

# docker inspect -f 'wp_db: Memory={{.HostConfig.Memory}} NanoCpus={{.HostConfig.NanoCpus}} OOMKilled={{.State.OOMKilled}}' wp_db
wp_db: Memory=536870912 NanoCpus=500000000 OOMKilled=false

# docker inspect -f 'wp_web: Memory={{.HostConfig.Memory}} NanoCpus={{.HostConfig.NanoCpus}} OOMKilled={{.State.OOMKilled}}' wp_web
wp_web: Memory=536870912 NanoCpus=500000000 OOMKilled=false
```
Проверки:

- Сайт после пересоздания отвечает 200 OK.
- Данные и запись сохранились, так как лежат на хосте в /wp/db_data и /wp/wp_data.
- Memory = 536870912 байт (512 МиБ), NanoCpus = 500000000 (0.5 CPU), OOMKilled=false.
