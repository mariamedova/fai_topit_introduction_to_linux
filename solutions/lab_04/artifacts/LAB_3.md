Артефакт 3.1. Состояние раздела до расширения
```
# umount /mnt/disk1
# fdisk -l /dev/sdb
Диск /dev/sdb: 2 GiB, 2147483648 байт, 4194304 секторов
Disk model: VBOX HARDDISK   
Единицы: секторов по 1 * 512 = 512 байт
Размер сектора (логический/физический): 512 байт / 512 байт
Тип метки диска: gpt
Идентификатор диска: 5D5026DB-B9F0-48B9-9D2E-83E5054F7EF3

Устр-во    начало   Конец Секторы Размер Тип
/dev/sdb1    2048 2099199 2097152     1G Файловая система Linux
```

Артефакт 3.2. Пересоздание раздела на весь диск и состояние после
```
# fdisk /dev/sdb
# Выполнено:
# d -> 1 (удалить раздел)
# n -> 1 -> первый сектор 2048 -> Enter (до конца диска)
# На вопрос "Do you want to remove the signature? [Y] Да/[N] Нет:" введено N
# w (записать)

# partprobe /dev/sdb
# fdisk -l /dev/sdb
Диск /dev/sdb: 2 GiB, 2147483648 байт, 4194304 секторов
Disk model: VBOX HARDDISK   
Единицы: секторов по 1 * 512 = 512 байт
Размер сектора (логический/физический): 512 байт / 512 байт
Тип метки диска: gpt
Идентификатор диска: 5D5026DB-B9F0-48B9-9D2E-83E5054F7EF3

Устр-во    начало   Конец Секторы Размер Тип
/dev/sdb1    2048 4192255 4190208     2G Файловая система Linux
```

Артефакт 3.3. Проверка и расширение файловой системы, проверка сохранности данных
```
# e2fsck -f -y /dev/sdb1
e2fsck 1.47.2 (1-Jan-2025)
Pass 1: Checking inodes, blocks, and sizes
Pass 2: Checking directory structure
Pass 3: Checking directory connectivity
Pass 4: Checking reference counts
Pass 5: Checking group summary information
/dev/sdb1: 13/65536 files (0.0% non-contiguous), 13020/262144 blocks

# resize2fs /dev/sdb1
resize2fs 1.47.2 (1-Jan-2025)
Resizing the filesystem on /dev/sdb1 to 523776 (4k) blocks.
The filesystem on /dev/sdb1 is now 523776 (4k) blocks long.

# mount /dev/sdb1 /mnt/disk1
# df -h /mnt/disk1
Файловая система Размер Использовано  Дост Использовано% Смонтировано в
/dev/sdb1          2,0G         284K  1,9G            1% /mnt/disk1

# cat /mnt/disk1/testfile.txt
LinuxDebian13
```
