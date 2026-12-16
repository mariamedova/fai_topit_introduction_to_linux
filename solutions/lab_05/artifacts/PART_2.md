# Артефакт 2.1. Скачивание образов nginx и ubuntu, список образов
```
# docker pull nginx && docker pull ubuntu
Status: Downloaded newer image for nginx:latest
Status: Downloaded newer image for ubuntu:latest

# docker images
IMAGE                ID             DISK USAGE   CONTENT SIZE   EXTRA
hello-world:latest   8c1bdbe92e92       25.9kB         9.49kB   U    
nginx:latest         de707b1306d4        255MB         69.8MB        
ubuntu:latest        a8417def3fc3        163MB         45.9MB        
```

# Артефакт 2.2. Жизненный цикл web1: create → start → stop
```
# docker create --name web1 nginx
893cc9ea43fce362271fd0130bbd16930a15defe03e9adebb3e017102db4d400

# docker ps
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES

# docker start web1
web1

# docker ps
CONTAINER ID   IMAGE     COMMAND                  CREATED          STATUS         PORTS     NAMES
893cc9ea43fc   nginx     "/docker-entrypoint.…"   52 seconds ago   Up 5 seconds   80/tcp    web1

# docker stop web1
web1

# docker ps -a
CONTAINER ID   IMAGE         COMMAND                  CREATED          STATUS                      PORTS     NAMES
893cc9ea43fc   nginx         "/docker-entrypoint.…"   2 minutes ago    Exited (0) 8 seconds ago              web1
2e288a95da2c   hello-world   "/hello"                 10 minutes ago   Exited (0) 10 minutes ago             sharp_sutherland
```

# Артефакт 2.3. Разные способы запуска контейнеров (web2, u1, одноразовый, web3)
```
# docker run -d --name web2 nginx:latest
0a547dabc6447558d3dfc514701920b2fd227475afffe67cf2f85965b40a1b7e

# docker run --rm ubuntu echo "Hello, Docker!"
Hello, Docker!

# docker run -d --name web3 --memory=256m --cpus=0.5 nginx
3b3c99219a802b7680c03048469df1be28517f63b24590b224143f8fd6850148

# docker run -it --name u1 ubuntu:latest bash
root@af112be988f0:/# exit
exit

# docker ps -a
CONTAINER ID   IMAGE         COMMAND                  CREATED              STATUS                      PORTS     NAMES
af112be988f0   ubuntu        "bash"                   About a minute ago   Exited (0) 53 seconds ago             u1
3b3c99219a80   nginx         "/docker-entrypoint.…"   6 minutes ago        Up 6 minutes                80/tcp    web3
0a547dabc644   nginx         "/docker-entrypoint.…"   10 minutes ago       Up 10 minutes               80/tcp    web2
893cc9ea43fc   nginx         "/docker-entrypoint.…"   14 minutes ago       Exited (0) 12 minutes ago             web1
2e288a95da2c   hello-world   "/hello"                 22 minutes ago       Exited (0) 22 minutes ago             sharp_sutherland
Артефакт 2.4. Логи и процессы web2, сопоставление PID хоста и контейнера
text
# docker logs web2
/docker-entrypoint.sh: Configuration complete; ready for start up
2026/12/14 11:45:55 [notice] 1#1: using the "epoll" event method
2026/12/14 11:45:55 [notice] 1#1: nginx/1.31.11
2026/12/14 11:45:55 [notice] 1#1: OS: Linux 6.12.107+deb13-amd64
2026/12/14 11:45:55 [notice] 1#1: start worker processes
2026/12/14 11:45:55 [notice] 1#1: start worker process 28

# docker top web2
UID                 PID                 PPID                C                   STIME               TTY                 TIME                CMD
root                9797                9775                0                   14:45               ?                   00:00:00            nginx: master process nginx -g daemon off;
tss                 9842                9797                0                   14:45               ?                   00:00:00            nginx: worker process

# ps -ef | grep '[n]ginx'
root        9797    9775  0 14:45 ?        00:00:00 nginx: master process nginx -g daemon off;
tss         9842    9797  0 14:45 ?        00:00:00 nginx: worker process
root        9981    9955  0 14:49 ?        00:00:00 nginx: master process nginx -g daemon off;
tss        10027    9981  0 14:49 ?        00:00:00 nginx: worker process

# docker inspect -f '{{.State.Pid}}' web2
9797

# grep NSpid /proc/$PID/status   (PID=9797)
NSpid:	9797	1

# pstree -sp 9797
systemd(1)---containerd-shim(9775)---nginx(9797)---nginx(9842)
Объяснение: один и тот же процесс nginx имеет два PID, потому что контейнер запущен в собственном пространстве имён PID (PID namespace). На хосте (в корневом namespace) процесс виден под своим «хостовым» PID — 9797, а внутри контейнера этот же процесс является главным и получает PID 1. Это видно в /proc/9797/status в строке NSpid: 9797 1 (второе число — PID внутри контейнера). На хосте процесс виден потому, что контейнер — это обычный процесс, использующий общее ядро Linux; корневое пространство имён видит все процессы, а пространство контейнера — только свои. Родитель процесса — containerd-shim (9775), который запущен от systemd.
```

# Артефакт 2.5. Выполнение команд внутри работающего контейнера (docker exec)
```
# docker exec web2 ls /
bin
boot
dev
docker-entrypoint.d
docker-entrypoint.sh
etc
home
lib
lib64
media
mnt
opt
proc
root
run
sbin
srv
sys
tmp
usr
var

# docker exec -it web2 bash
root@0a547dabc644:/# ls -l /etc/nginx
total 32
drwxr-xr-x 1 root root 4096 Dec 14 11:45 conf.d
-rw-r--r-- 1 root root 1007 Dec  2 17:52 fastcgi_params
-rw-r--r-- 1 root root 5349 Dec  2 17:52 mime.types
lrwxrwxrwx 1 root root   22 Dec  2 18:09 modules -> /usr/lib/nginx/modules
-rw-r--r-- 1 root root  644 Dec  2 18:09 nginx.conf
-rw-r--r-- 1 root root  636 Dec  2 17:52 scgi_params
-rw-r--r-- 1 root root  664 Dec  2 17:52 uwsgi_params
root@0a547dabc644:/# exit
exit
```

# Артефакт 2.6. Статистика ресурсов и свойства web3
```
# docker stats --no-stream
CONTAINER ID   NAME      CPU %     MEM USAGE / LIMIT     MEM %     NET I/O         BLOCK I/O     PIDS
3b3c99219a80   web3      0.00%     2.641MiB / 256MiB     1.03%     4.16kB / 126B   0B / 12.3kB   2
0a547dabc644   web2      0.00%     2.684MiB / 1.928GiB   0.14%     4.74kB / 126B   0B / 16.4kB   2

# docker inspect web3 (фрагмент HostConfig и NetworkSettings)
"Memory": 268435456,
"NanoCpus": 500000000,
"OomKilled": false,
"Pid": 9981,
...
"IPAddress": "172.17.0.3",
"Gateway": "172.17.0.1",
"MacAddress": "52:05:42:bb:d3:5e"
Ключевые поля web3:

IP-адрес: 172.17.0.3

Memory: 268435456 байт (256 МиБ)

NanoCpus: 500000000 (0.5 CPU)
```

# Артефакт 2.7. Массовая уборка контейнеров
```
# hostname
LinuxDebian13

# docker ps -a
CONTAINER ID   IMAGE         COMMAND                  CREATED          STATUS                      PORTS     NAMES
af112be988f0   ubuntu        "bash"                   35 minutes ago   Exited (0) 34 minutes ago             u1
3b3c99219a80   nginx         "/docker-entrypoint.…"   40 minutes ago   Up 40 minutes               80/tcp    web3
0a547dabc644   nginx         "/docker-entrypoint.…"   43 minutes ago   Up 43 minutes               80/tcp    web2
893cc9ea43fc   nginx         "/docker-entrypoint.…"   48 minutes ago   Exited (0) 46 minutes ago             web1
2e288a95da2c   hello-world   "/hello"                 56 minutes ago   Exited (0) 56 minutes ago             sharp_sutherland

# docker rm -f $(docker ps -aq)
af112be988f0
3b3c99219a80
0a547dabc644
893cc9ea43fc
2e288a95da2c

# docker ps -a
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
Артефакт 2.8. Однострочник с подтверждением I AM SURE и проверка трёх случаев
Однострочник:

bash
read -rp "Введите I AM SURE для удаления: " ans; if [ "$ans" = "I AM SURE" ]; then docker ps -aq | xargs -r docker rm -f; else echo "CANCELED"; fi
Созданы 3 контейнера для проверки:

text
# docker run -d nginx
5a5b579edf670d28500e87c994b6be7d4f8cfa46f961396f9f675e3900c369ee
# docker run -d nginx
0d093a6ecbc046467575c843e8ce831ca63c88b43ad37c5a314ecd5818bac5ca
# docker run -d nginx
99eab9d4fcb2f050b359c706fa81deeba3c11880ef381a51d4d50f5e8c3d9f4a

# docker ps -a
CONTAINER ID   IMAGE     COMMAND                  CREATED          STATUS          PORTS     NAMES
99eab9d4fcb2   nginx     "/docker-entrypoint.…"   8 seconds ago    Up 7 seconds    80/tcp    silly_antonelli
0d093a6ecbc0   nginx     "/docker-entrypoint.…"   10 seconds ago   Up 9 seconds    80/tcp    boring_hertz
5a5b579edf67   nginx     "/docker-entrypoint.…"   14 seconds ago   Up 13 seconds   80/tcp    frosty_swartz
```
Тест 1 — неверный ввод (no):

```
Введите I AM SURE для удаления: no
CANCELED
Контейнеры остались на месте (docker ps -a показывает все 3).
```
Тест 2 — верный ввод (I AM SURE):
```
Введите I AM SURE для удаления: I AM SURE
99eab9d4fcb2
0d093a6ecbc0
5a5b579edf67

# docker ps -a
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
Все контейнеры удалены.
```
Тест 3 — пустой список (контейнеров нет), ввод I AM SURE:
```
Введите I AM SURE для удаления: I AM SURE
Команда завершилась без ошибки (ключ -r у xargs не запускает docker rm -f при пустом списке).
```
