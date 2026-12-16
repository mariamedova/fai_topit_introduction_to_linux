# Артефакт 4.1. Bind mount (монтирование каталога хоста)
```
# mkdir -p /tmp/realdir
# echo "hello from host" > /tmp/realdir/hostfile.txt
# docker run -d --name d1 -v /tmp/realdir:/app ubuntu sleep infinity
f63d2a30a9b4ee6a2cfacb61e858541887428138e3b78a3839e963a88b213bcf

# docker exec d1 ls -l /app
total 4
-rw-r--r-- 1 root root 16 Dec 14 14:01 hostfile.txt

# docker exec d1 cat /app/hostfile.txt
hello from host

# docker exec d1 sh -c 'echo "hello from container" > /app/containerfile.txt'
# ls -l /tmp/realdir
-rw-r--r-- 1 root root 21 Dec 14 17:06 containerfile.txt
-rw-r--r-- 1 root root 16 Dec 14 17:01 hostfile.txt
# cat /tmp/realdir/containerfile.txt
hello from container
```
Bind mount работает в обе стороны: файл хоста виден в контейнере, а файл, созданный в контейнере, появляется на хосте.

# Артефакт 4.2. Именованный том my_data и сохранение данных после удаления контейнера
```
# docker volume create my_data
my_data

# docker run -d --name d2 -v my_data:/data ubuntu sleep infinity
597351257ebe8fe4ef3865dea4252eb89df66c108f53921c0cda399d39e1e6f5

# docker exec d2 sh -c 'echo "data inside volume" > /data/volfile.txt'
# docker exec d2 ls -l /data
total 4
-rw-r--r-- 1 root root 19 Dec 14 14:12 volfile.txt
# docker exec d2 cat /data/volfile.txt
data inside volume

# Удаляем d2 и запускаем новый контейнер d3 с тем же томом
# docker rm -f d2
d2
# docker run -d --name d3 -v my_data:/data ubuntu sleep infinity
f235a5af8b02a4b9094ea23d2406d36cbf824e1637323a4f442f2ad3e390aa65

# docker exec d3 ls -l /data
total 4
-rw-r--r-- 1 root root 19 Dec 14 14:12 volfile.txt
# docker exec d3 cat /data/volfile.txt
data inside volume

# docker volume ls
DRIVER    VOLUME NAME
local     my_data

# docker volume inspect my_data
[
    {
        "CreatedAt": "2026-12-14T17:11:00+03:00",
        "Driver": "local",
        "Labels": null,
        "Mountpoint": "/var/lib/docker/volumes/my_data/_data",
        "Name": "my_data",
        "Options": null,
        "Scope": "local"
    }
]
```
Данные сохранились после удаления d2; путь тома на хосте: /var/lib/docker/volumes/my_data/_data.

# Артефакт 4.3. Копирование файлов docker cp
```
# echo "copied from host" > /tmp/cp_host.txt
# docker cp /tmp/cp_host.txt d3:/tmp/cp_in_container.txt
# docker exec d3 cat /tmp/cp_in_container.txt
copied from host

# docker exec d3 sh -c 'echo "copied from container" > /tmp/cp_from_container.txt'
# docker cp d3:/tmp/cp_from_container.txt /tmp/cp_out_host.txt
# cat /tmp/cp_out_host.txt
copied from container
```
# Артефакт 4.4. Публикация порта 8080:80 и проверка curl / ss
```
# docker run -d --name web -p 8080:80 nginx
04dc9101902069d5b9869c8b754de412f3b15e39eb368473c82a4c294d04efa

# curl -I http://localhost:8080
HTTP/1.1 200 OK
Server: nginx/1.31.11
Date: Mon, 14 Dec 2026 14:28:47 GMT
Content-Type: text/html
Content-Length: 896
Last-Modified: Wed, 02 Dec 2026 17:52:24 GMT
Connection: keep-alive
ETag: "6b105ad8-380"
Accept-Ranges: bytes

# ss -ltnp | grep 8080
LISTEN 0      4096         0.0.0.0:8080      0.0.0.0:*    users:(("docker-proxy",pid=12997,fd=8))
LISTEN 0      4096            [::]:8080         [::]:*    users:(("docker-proxy",pid=13001,fd=8))
```

# Артефакт 4.5. Пользовательская сеть my_network и DNS по имени
```
# docker network create my_network
...
# docker run -dit --name u1 --network my_network my-ubuntu:1.0
# docker run -dit --name u2 --network my_network my-ubuntu:1.0
# docker exec u1 ping -c 2 u2
PING u2 (172.18.0.3) 56(84) bytes of data.
64 bytes from u2.my_network (172.18.0.3): icmp_seq=1 ttl=64 time=0.080 ms
64 bytes from u2.my_network (172.18.0.3): icmp_seq=2 ttl=64 time=0.060 ms

# docker network inspect my_network (фрагмент Containers)
"Name": "u1",
"IPv4Address": "172.18.0.2/16",
...
"Name": "u2",
"IPv4Address": "172.18.0.3/16",
...
"Subnets": {
    "172.18.0.0/16": {
        "IPsInUse": 5,
        "DynamicIPsAvailable": 65531
    }
}
```
Контейнеры в пользовательской сети my_network обращаются друг к другу по именам (u1 → u2), Docker DNS разрешает имя u2 в 172.18.0.3.

# Артефакт 4.6. Уборка ресурсов Части 4 по именам
```
# docker rm -f d1 d3 u1 u2
...
# docker volume rm my_data
my_data
# docker network rm my_network
my_network

# docker ps -a
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES

# docker volume ls
DRIVER    VOLUME NAME

# docker network ls
NETWORK ID     NAME      DRIVER    SCOPE
d48419f3c717   bridge    bridge    local
d776e6d5bdfd   host      host      local
63ecd6c4985e   none      null      local
```
