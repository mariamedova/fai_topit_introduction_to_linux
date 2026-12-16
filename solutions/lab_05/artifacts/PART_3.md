# Артефакт 3.1. Изменения контейнера base (docker diff)
Контейнер base запущен из ubuntu, внутри установлен nano:

```
# docker run -dit --name base ubuntu
7165019a2321c675b7dfafc34d88458beec8879a69a3e4c9d8c7aa35e896d5b4

# docker exec -it base bash
root@7165019a2321:# apt-get update && apt-get install -y nano
...
Setting up nano (8.7.1-1ubuntu0.1) ...
root@7165019a2321:/# exit
exit

# docker diff base (первые 20 строк / фрагмент)
A /usr/share/nano/lua.nanorc
A /usr/share/nano/markdown.nanorc
A /usr/share/nano/c.nanorc
A /usr/share/nano/haskell.nanorc
A /usr/share/nano/java.nanorc
A /usr/share/nano/po.nanorc
A /usr/share/nano/texinfo.nanorc
A /usr/share/nano/cmake.nanorc
A /usr/share/nano/extra
A /usr/share/nano/extra/haskell.nanorc
A /usr/share/nano/extra/povray.nanorc
A /usr/share/nano/extra/spec.nanorc
A /usr/share/nano/extra/ada.nanorc
A /usr/share/nano/extra/fortran.nanorc
A /usr/share/nano/groff.nanorc
A /usr/share/nano/html.nanorc
A /usr/share/nano/nanorc.nanorc
A /usr/share/nano/nftables.nanorc
A /usr/share/nano/tex.nanorc
A /usr/share/nano/changelog.nanorc
...
# docker diff base | grep nano
A /usr/bin/nano
A /usr/share/man/man1/nano.1.gz
...
```
Буквы в docker diff: A (Added) — файл добавлен в контейнер, C (Changed) — изменён, D (Deleted) — удалён.


# Артефакт 3.2. Проверка, что исходный образ ubuntu не изменился
```
# docker run --rm ubuntu which nano
# echo "Код возврата: $?"
Код возврата: 1
```
Исходный образ ubuntu не изменился: установка nano попала только в изменяемый слой контейнера base, а which nano в свежем контейнере из ubuntu не находит утилиту.

# Артефакт 3.3. Фиксация изменений через docker commit и история слоёв
```
# docker commit base my_ubuntu_nano
sha256:a5c1636d44ed3e472d071bbec326adb9ce40c354755ee6d9aea4a3b344a759b0

# docker images
IMAGE                ID             DISK USAGE   CONTENT SIZE   EXTRA
hello-world:latest   8c1bdbe92e92       25.9kB         9.49kB   U    
my_ubuntu_nano:latest a5c1636d44ed        240MB         75.6MB
nginx:latest         de707b1306d4        255MB         69.8MB
ubuntu:latest        a8417def3fc3        163MB         45.9MB   U    

# docker image history my_ubuntu_nano
IMAGE          CREATED         CREATED BY                                      SIZE      COMMENT
a5c1636d44ed   About a minute ago /bin/bash                                   47.6MB
a8417def3fc3   2 weeks ago     umoci raw add-layer --image /home/buildd/ro... 12.3kB
<missing>      2 weeks ago     umoci config --image /home/buildd/rockcraft... 0B
...
```
Новый верхний слой — a5c1636d44ed, создан командой /bin/bash, размер 47.6MB.

# Артефакт 3.4. Проверка nano в образе my_ubuntu_nano и удаление контейнера base
```
# docker run --rm my_ubuntu_nano which nano
/usr/bin/nano

# docker rm -f base
base

# docker run --rm my_ubuntu_nano which nano
/usr/bin/nano

# docker ps -a
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```
nano остался доступен, потому что изменения были зафиксированы в самом образе my_ubuntu_nano, а не в удалённом контейнере.

# Артефакт 3.5. Создание Dockerfile и сборка образа my-ubuntu:1.0
```
dockerfile
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y nano iputils-ping && rm -rf /var/lib/apt/lists/*
CMD ["/bin/bash"]

# cd /root/my_ubuntu_build
# docker build -t my-ubuntu:1.0 .
...
# docker run --rm my-ubuntu:1.0 sh -c "which nano && which ping"
/usr/bin/nano
/usr/bin/ping
```
# Артефакт 3.6. Сравнение образов my_ubuntu_nano (commit) и my-ubuntu:1.0 (Dockerfile)
```
# docker images
IMAGE                ID             DISK USAGE   CONTENT SIZE   EXTRA
hello-world:latest   8c1bdbe92e92       25.9kB         9.49kB   U    
my-ubuntu:1.0        530bdf18cf60        121MB         30.4MB
my_ubuntu_nano:latest a5c1636d44ed        240MB         75.6MB
nginx:latest         de707b1306d4        255MB         69.8MB
ubuntu:latest        a8417def3fc3        163MB         45.9MB

# docker image history my-ubuntu:1.0
IMAGE          CREATED         CREATED BY                                      SIZE      COMMENT
530bdf18cf60   3 minutes ago   CMD ["/bin/bash"]                               0B        buildkit.dockerfile.v0
<missing>      3 minutes ago   RUN /bin/sh -c apt-get update && apt-get ins... 45.4MB    buildkit.dockerfile.v0
<missing>      3 weeks ago     /bin/sh -c #(nop) CMD ["/bin/bash"]             0B
<missing>      3 weeks ago     /bin/sh -c #(nop) ADD file:99999b0090aa60eb3... 77.7MB
...
```
Выводы:

- Образ из Dockerfile (my-ubuntu:1.0) компактнее: 121MB / 30.4MB против 240MB / 75.6MB у my_ubuntu_nano.
- В истории my-ubuntu:1.0 видно, что образ собран через buildkit.dockerfile.v0 и содержит прозрачный слой RUN /bin/sh -c apt-get update ..., а у my_ubuntu_nano верхний слой — просто /bin/bash без описания действий.
- По истории слоёв и размеру можно понять, как получен образ: у Dockerfile-образа виден рецепт и очистка кеша apt, у commit-образа — непрозрачный слой со всем содержимым контейнера.

# Артефакт 3.7. Удаление образа my_ubuntu_nano
```
# docker rmi my_ubuntu_nano
Untagged: my_ubuntu_nano:latest
Deleted: sha256:a5c1636d44ed3e472d071bbec326adb9ce40c354755ee6d9aea4a3b344a759b0

# docker images

IMAGE                ID             DISK USAGE   CONTENT SIZE   EXTRA
hello-world:latest   8c1bdbe92e92       25.9kB         9.49kB   U    
my-ubuntu:1.0        530bdf18cf60        121MB         30.4MB
nginx:latest         de707b1306d4        255MB         69.8MB
ubuntu:latest        a8417def3fc3        163MB         45.9MB
```
