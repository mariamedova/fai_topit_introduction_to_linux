# Артефакт 1.1. Установка Docker Engine из официального репозитория
Добавлен ключ и репозиторий Docker для Debian Trixie, установлены пакеты docker-ce, docker-ce-cli, containerd.io, docker-buildx-plugin, docker-compose-plugin:

```
# cat /etc/apt/sources.list.d/docker.list
deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian trixie stable

# apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
Установка:
  containerd.io         docker-ce      docker-compose-plugin
  docker-buildx-plugin  docker-ce-cli
Настраивается пакет docker-ce (5:29.10.2-1~debian.13~trixie) …
Created symlink '/etc/systemd/system/multi-user.target.wants/docker.service' → '/usr/lib/systemd/system/docker.service'.
Created symlink '/etc/systemd/system/sockets.target.wants/docker.socket' → '/usr/lib/systemd/system/docker.socket'.
```

# Артефакт 1.2. Проверка службы Docker
```
# systemctl status docker --no-pager
● docker.service - Docker Application Container Engine
     Loaded: loaded (/usr/lib/systemd/system/docker.service; enabled; preset: enabled)
     Active: active (running) since Mon 2026-12-14 14:28:57 MSK; 2min 50s ago
TriggeredBy: ● docker.socket
   Main PID: 9094 (dockerd)
      Tasks: 8
     Memory: 39.6M (peak: 40.4M)
        CPU: 1.651s
     CGroup: /system.slice/docker.service
             └─9094 /usr/bin/dockerd -H fd:// --containerd=/run/containerd/containerd.sock
```

# Артефакт 1.3. Тестовый запуск hello-world и объяснение шагов
```
# docker run hello-world
Unable to find image 'hello-world:latest' locally
latest: Pulling from library/hello-world
4f55086f7dd0: Pull complete
d5e71e642bf5: Download complete
Digest: sha256:8c1bdbe92e92a6c632bd8ece95b3547a40c7607df1e44fd91f649a030a4abdd1
Status: Downloaded newer image for hello-world:latest

Hello from Docker!
This message shows that your installation appears to be working correctly.

To generate this message, Docker took the following steps:
 1. The Docker client contacted the Docker daemon.
 2. The Docker daemon pulled the "hello-world" image from the Docker Hub.
    (amd64)
 3. The Docker daemon created a new container from that image which runs the
    executable that produces the output you are currently reading.
 4. The Docker daemon streamed that output to the Docker client, which sent it
    to your terminal.
Docker выполнил: клиент docker подключился к демону dockerd; демон скачал образ hello-world из Docker Hub для архитектуры amd64; создал контейнер из образа и запустил его; передал вывод контейнера клиенту, который вывел его в терминал.
```

# Артефакт 1.4. Версии клиента и сервера (docker version)
```
# docker version
Client: Docker Engine - Community
 Version:           29.10.2
 API version:       1.57
 Go version:        go1.27.5
 Git commit:        57d3ebd
 Built:             Thu Dec 10 20:26:19 2026
 OS/Arch:           linux/amd64
 Context:           default

Server: Docker Engine - Community
 Engine:
  Version:          29.10.2
  API version:      1.57 (minimum version 1.40)
  Go version:       go1.27.5
  Git commit:       d47b472
  Built:            Thu Dec 10 20:26:11 2026
  OS/Arch:          linux/amd64
  Experimental:     false
 containerd:
  Version:          v2.4.3
  GitCommit:        4c315d1b6e22360ebab31214e9e4302f503988df
 runc:
  Version:          1.5.3
  GitCommit:        v1.5.3-0-g46365c62
 docker-init:
  Version:          0.19.0
  GitCommit:        de40ad0
```

# Артефакт 1.5. Сводная информация (docker system info)
```
# docker system info
Client: Docker Engine - Community
 Version:    29.10.2
 Context:    default
 Debug Mode: false
 Plugins:
  buildx: Docker Buildx (Docker Inc.)
    Version:  v0.39.1
  compose: Docker Compose (Docker Inc.)
    Version:  v5.8.1

Server:
 Containers: 1
  Running: 0
  Paused: 0
  Stopped: 1
 Images: 1
 Server Version: 29.10.2
 Storage Driver: overlayfs
  driver-type: io.containerd.snapshotter.v1
 Logging Driver: json-file
 Cgroup Driver: systemd
 Cgroup Version: 2
 Kernel Version: 6.12.107+deb13-amd64
 Operating System: Debian GNU/Linux 13 (trixie)
 OSType: linux
 Architecture: x86_64
 CPUs: 1
 Total Memory: 1.928GiB
 Name: LinuxDebian13
 Docker Root Dir: /var/lib/docker
 Firewall Backend: iptables
Найденные ключевые параметры:

Версия Docker Engine (клиент и сервер): 29.10.2

Storage Driver: overlayfs (containerd-snapshotter)

На момент первого вывода: образов — 1, контейнеров — 1 (остановлен 1)
```
