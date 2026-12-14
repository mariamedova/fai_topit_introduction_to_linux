Артефакт 2.1. Параметры корневой файловой системы
```
# ROOT_DEV=$(findmnt -no SOURCE /)
# echo "Корень находится на $ROOT_DEV"
Корень находится на /dev/sda1

# tune2fs -l $ROOT_DEV | egrep -i "magic|state|inode count|block count|reserved block count|free blocks|free inodes|last write time|mount count"
Filesystem magic number:  0xEF53
Filesystem state:         clean
Inode count:              1240320
Block count:              4960256
Reserved block count:     248012
Free blocks:              3093733
Free inodes:              1087930
Last write time:          Sun Dec 13 14:16:23 2026
Mount count:              13
Maximum mount count:      -1
```

Артефакт 2.2. Использование inode корневой ФС
```
# df -i /
Файловая система  Инодов Использовано Свободно Использовано% Смонтировано в
/dev/sda1        1240320      152394  1087926          13% /
```

Артефакт 2.3. Изменение доли зарезервированных блоков для /dev/sdb1 (5% → 1%)
```
# tune2fs -l /dev/sdb1 | egrep -i "block count|reserved block count"
Block count:              262144
Reserved block count:     13107

# tune2fs -m 1 /dev/sdb1
tune2fs 1.47.2 (1-Jan-2025)
Setting reserved blocks percentage to 1% (2621 blocks)

# tune2fs -l /dev/sdb1 | egrep -i "block count|reserved block count"
Block count:              262144
Reserved block count:     2621
```
