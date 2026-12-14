Артефакт 1.1. Определение нового диска и его параметров
```
# lsblk -o NAME,SIZE,TYPE,MODEL
NAME    SIZE TYPE MODEL
sda      20G disk VBOX HARDDISK
├─sda1 18,9G part 
├─sda2    1K part 
└─sda5  1,1G part 
sdb       2G disk VBOX HARDDISK
sr0    1024M rom  VBOX CD-ROM

# blockdev --getss /dev/sdb
512

# blockdev --getsz /dev/sdb
4194304

# fdisk -l /dev/sdb
Диск /dev/sdb: 2 GiB, 2147483648 байт, 4194304 секторов
Disk model: VBOX HARDDISK   
Единицы: секторов по 1 * 512 = 512 байт
Размер сектора (логический/физический): 512 байт / 512 байт
Размер I/O (минимальный/оптимальный): 512 байт / 512 байт
```

Артефакт 1.2. Создание таблицы GPT и раздела 1 ГБ
```
# fdisk /dev/sdb
# В интерактивном режиме выполнено: g -> n -> 1 -> Enter -> +1G -> w
Created a new GPT disklabel (GUID: 5D5026DB-B9F0-48B9-9D2E-83E5054F7EF3).
Создан новый раздел 1 с типом 'Linux filesystem' и размером 1 GiB.

# partprobe /dev/sdb
# lsblk -o NAME,SIZE,TYPE,PARTUUID /dev/sdb
NAME   SIZE TYPE PARTUUID
sdb      2G disk 
└─sdb1   1G part f59593fe-66cb-4f55-b441-46dff6caeea5

# fdisk -l /dev/sdb
Диск /dev/sdb: 2 GiB, 2147483648 байт, 4194304 секторов
Единицы: секторов по 1 * 512 = 512 байт
Тип метки диска: gpt
Идентификатор диска: 5D5026DB-B9F0-48B9-9D2E-83E5054F7EF3

Устр-во    начало   Конец Секторы Размер Тип
/dev/sdb1    2048 2099199 2097152     1G Файловая система Linux
```

Артефакт 1.3. Создание файловой системы ext4 и определение UUID
```
# mkfs.ext4 /dev/sdb1
mke2fs 1.47.2 (1-Jan-2025)
Creating filesystem with 262144 4k blocks and 65536 inodes
Filesystem UUID: 260d9aa8-4b2c-4eac-bf9c-40463e897c9b
Superblock backups stored on blocks: 
	32768, 98304, 163840, 229376

Allocating group tables: 0/8   done                            
Writing inode tables: 0/8   done                            
Creating journal (8192 blocks): done
Writing superblocks and filesystem accounting information: 0/8   done

# blkid /dev/sdb1
/dev/sdb1: UUID="260d9aa8-4b2c-4eac-bf9c-40463e897c9b" BLOCK_SIZE="4096" TYPE="ext4" PARTUUID="f59593fe-66cb-4f55-b441-46dff6caeea5"
```

Артефакт 1.4. Монтирование ФС, проверка записи файла и свободного места
```
# mkdir -p /mnt/disk1
# mount /dev/sdb1 /mnt/disk1
# findmnt /mnt/disk1
TARGET     SOURCE    FSTYPE OPTIONS
/mnt/disk1 /dev/sdb1 ext4   rw,relatime

# cp /etc/hostname /mnt/disk1/testfile.txt
# cat /mnt/disk1/testfile.txt
LinuxDebian13

# ls -l /mnt/disk1
итого 20
drwx------ 2 root root 16384 дек 13 13:41 lost+found
-rw-r--r-- 1 root root    14 дек 13 13:50 testfile.txt

# df -h
Файловая система Размер Использовано  Дост Использовано% Смонтировано в
udev               951M            0  951M            0% /dev
tmpfs              198M         1,2M  197M            1% /run
/dev/sda1           19G         6,7G   11G           39% /
tmpfs              987M          12K  987M            1% /dev/shm
tmpfs              5,0M            0  5,0M            0% /run/lock
tmpfs              987M          16K  987M            1% /tmp
tmpfs              198M         108K  198M            1% /run/user/1000
tmpfs              198M          56K  198M            1% /run/user/0
/dev/sdb1          974M         284K  906M            1% /mnt/disk1
tmpfs              1,0M            0  1,0M            0% /run/credentials/systemd-journald.service
```

