Артефакт 4.1. Подготовка физических томов (PV)
```
# lsblk -o NAME,SIZE,TYPE,MODEL
NAME    SIZE TYPE MODEL
sda      20G disk VBOX HARDDISK
├─sda1 18,9G part 
├─sda2    1K part 
└─sda5  1,1G part 
sdb       2G disk VBOX HARDDISK
└─sdb1    2G part 
sdc       2G disk VBOX HARDDISK
sdd       2G disk VBOX HARDDISK
sde       2G disk VBOX HARDDISK
sdf       2G disk VBOX HARDDISK
sdg       2G disk VBOX HARDDISK
sdh       2G disk VBOX HARDDISK
sdi       2G disk VBOX HARDDISK
sr0    1024M rom  VBOX CD-ROM

# for d in c d e f g h i; do parted -s /dev/sd$d mklabel gpt mkpart primary 0% 100% set 1 lvm on; done
# partprobe
# lsblk
NAME   MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS
sda      8:0    0   20G  0 disk 
├─sda1   8:1    0 18,9G  0 part /
├─sda2   8:2    0    1K  0 part 
└─sda5   8:5    0  1,1G  0 part [SWAP]
sdb      8:16   0    2G  0 disk 
└─sdb1   8:17   0    2G  0 part 
sdc      8:32   0    2G  0 disk 
└─sdc1   8:33   0    2G  0 part 
sdd      8:48   0    2G  0 disk 
└─sdd1   8:49   0    2G  0 part 
sde      8:64   0    2G  0 disk 
└─sde1   8:65   0    2G  0 part 
sdf      8:80   0    2G  0 disk 
└─sdf1   8:81   0    2G  0 part 
sdg      8:96   0    2G  0 disk 
└─sdg1   8:97   0    2G  0 part 
sdh      8:112  0    2G  0 disk 
└─sdh1   8:113  0    2G  0 part 
sdi      8:128  0    2G  0 disk 
└─sdi1   8:129  0    2G  0 part 
sr0     11:0    1 1024M  1 rom  

# pvcreate /dev/sdc1 /dev/sdd1 /dev/sde1 /dev/sdf1 /dev/sdg1 /dev/sdh1 /dev/sdi1
  Physical volume "/dev/sdc1" successfully created.
  Physical volume "/dev/sdd1" successfully created.
  Physical volume "/dev/sde1" successfully created.
  Physical volume "/dev/sdf1" successfully created.
  Physical volume "/dev/sdg1" successfully created.
  Physical volume "/dev/sdh1" successfully created.
  Physical volume "/dev/sdi1" successfully created.

# pvs
  PV         VG Fmt  Attr PSize  PFree 
  /dev/sdc1     lvm2 ---  <2,00g <2,00g
  /dev/sdd1     lvm2 ---  <2,00g <2,00g
  /dev/sde1     lvm2 ---  <2,00g <2,00g
  /dev/sdf1     lvm2 ---  <2,00g <2,00g
  /dev/sdg1     lvm2 ---  <2,00g <2,00g
  /dev/sdh1     lvm2 ---  <2,00g <2,00g
  /dev/sdi1     lvm2 ---  <2,00g <2,00g
```

Артефакт 4.2. Группа gr01 — линейный том
```
# vgcreate gr01 /dev/sdc1 /dev/sdd1
  Volume group "gr01" successfully created

# lvcreate -L 3G -n lv_linear gr01
  Logical volume "lv_linear" created.

# vgdisplay gr01 | grep -i "PE Size"
  PE Size               4,00 MiB

# mkfs.ext4 /dev/gr01/lv_linear
mke2fs 1.47.2 (1-Jan-2025)
Creating filesystem with 786432 4k blocks and 196608 inodes
Filesystem UUID: 01ec98f8-2298-4ed2-8728-80ea719bba1c
Superblock backups stored on blocks: 
	32768, 98304, 163840, 229376, 294912

Allocating group tables:  0/24     done                            
Writing inode tables:  0/24     done                            
Creating journal (16384 blocks): done
Writing superblocks and filesystem accounting information:  0/24     done

# mkdir -p /mnt/vol1
# mount /dev/gr01/lv_linear /mnt/vol1
# df -hT /mnt/vol1
Файловая система           Тип  Размер Использовано  Дост Использовано% Смонтировано в
/dev/mapper/gr01-lv_linear ext4   2,9G         792K  2,8G            1% /mnt/vol1
```

Артефакт 4.3. Группа gr02 — чередующийся том
```
# vgcreate gr02 /dev/sde1 /dev/sdf1
  Volume group "gr02" successfully created

# lvcreate -i 2 -I 64 -l 100%FREE -n lv_stripe gr02
  Logical volume "lv_stripe" created.

# mkfs.ext4 /dev/gr02/lv_stripe
mke2fs 1.47.2 (1-Jan-2025)
Creating filesystem with 1046528 4k blocks and 261632 inodes
Filesystem UUID: 9ba39bee-dcb4-44ba-862f-f9ab278c6fe5
Superblock backups stored on blocks: 
	32768, 98304, 163840, 229376, 294912, 819200, 884736

Allocating group tables:  0/32     done                            
Writing inode tables:  0/32     done                            
Creating journal (16384 blocks): done
Writing superblocks and filesystem accounting information:  0/32     done

# mkdir -p /mnt/vol2
# mount /dev/gr02/lv_stripe /mnt/vol2
# df -hT /mnt/vol2
Файловая система           Тип  Размер Использовано  Дост Использовано% Смонтировано в
/dev/mapper/gr02-lv_stripe ext4   3,9G         1,1M  3,7G            1% /mnt/vol2
Артефакт 4.4. Группа gr03 — зеркальный том (RAID1)
text
# vgcreate gr03 /dev/sdg1 /dev/sdh1
  Volume group "gr03" successfully created

# lvcreate --type raid1 -m 1 -L 1G -n lv_mirror gr03
  Logical volume "lv_mirror" created.

# lvs -a -o name,copy_percent,devices gr03
  LV                   Cpy%Sync Devices                                    
  lv_mirror            100,00   lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0]          /dev/sdg1(1)                               
  [lv_mirror_rimage_1]          /dev/sdh1(1)                               
  [lv_mirror_rmeta_0]           /dev/sdg1(0)                               
  [lv_mirror_rmeta_1]           /dev/sdh1(0)                               

# mkfs.ext4 /dev/gr03/lv_mirror
mke2fs 1.47.2 (1-Jan-2025)
Creating filesystem with 262144 4k blocks and 65536 inodes
Filesystem UUID: 795c2ee6-b2a5-426f-bb42-90b0fc41ded0
Superblock backups stored on blocks: 
	32768, 98304, 163840, 229376

Allocating group tables: 0/8   done                            
Writing inode tables: 0/8   done                            
Creating journal (8192 blocks): done
Writing superblocks and filesystem accounting information: 0/8   done

# mkdir -p /mnt/vol3
# mount /dev/gr03/lv_mirror /mnt/vol3
# df -hT /mnt/vol3
Файловая система           Тип  Размер Использовано  Дост Использовано% Смонтировано в
/dev/mapper/gr03-lv_mirror ext4   974M         280K  906M            1% /mnt/vol3
```

Артефакт 4.5. Расширение линейного тома на лету (добавление d7 = /dev/sdi1)

СОСТОЯНИЕ ДО РАСШИРЕНИЯ
```
# lsblk
NAME                        MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS
sda                           8:0    0   20G  0 disk 
├─sda1                        8:1    0 18,9G  0 part /
├─sda2                        8:2    0    1K  0 part 
└─sda5                        8:5    0  1,1G  0 part [SWAP]
sdb                           8:16   0    2G  0 disk 
└─sdb1                        8:17   0    2G  0 part 
sdc                           8:32   0    2G  0 disk 
└─sdc1                        8:33   0    2G  0 part 
  └─gr01-lv_linear          254:0    0    3G  0 lvm  /mnt/vol1
sdd                           8:48   0    2G  0 disk 
└─sdd1                        8:49   0    2G  0 part 
  └─gr01-lv_linear          254:0    0    3G  0 lvm  /mnt/vol1
sde                           8:64   0    2G  0 disk 
└─sde1                        8:65   0    2G  0 part 
  └─gr02-lv_stripe          254:1    0    4G  0 lvm  /mnt/vol2
sdf                           8:80   0    2G  0 disk 
└─sdf1                        8:81   0    2G  0 part 
  └─gr02-lv_stripe          254:1    0    4G  0 lvm  /mnt/vol2
sdg                           8:96   0    2G  0 disk 
└─sdg1                        8:97   0    2G  0 part 
  ├─gr03-lv_mirror_rmeta_0  254:2    0    4M  0 lvm  
  │ └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
  └─gr03-lv_mirror_rimage_0 254:3    0    1G  0 lvm  
    └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
sdh                           8:112  0    2G  0 disk 
└─sdh1                        8:113  0    2G  0 part 
  ├─gr03-lv_mirror_rmeta_1  254:4    0    4M  0 lvm  
  │ └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
  └─gr03-lv_mirror_rimage_1 254:5    0    1G  0 lvm  
    └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
sdi                           8:128  0    2G  0 disk 
└─sdi1                        8:129  0    2G  0 part 
sr0                          11:0    1 1024M  1 rom  

# lvs
  LV        VG   Attr       LSize Pool Origin Data%  Meta%  Move Log Cpy%Sync Convert
  lv_linear gr01 -wi-ao---- 3,00g                                                    
  lv_stripe gr02 -wi-ao---- 3,99g                                                    
  lv_mirror gr03 rwi-aor--- 1,00g                                    100,00          

# df -h /mnt/vol1
Файловая система           Размер Использовано  Дост Использовано% Смонтировано в
/dev/mapper/gr01-lv_linear   2,9G         792K  2,8G            1% /mnt/vol1
```
РАСШИРЕНИЕ
```
# vgextend gr01 /dev/sdi1
  Volume group "gr01" successfully extended

# lvextend -r -L +1G /dev/gr01/lv_linear
  File system ext4 found on gr01/lv_linear mounted at /mnt/vol1.
  Size of logical volume gr01/lv_linear changed from 3,00 GiB (768 extents) to 4,00 GiB (1024 extents).
  Extending file system ext4 to 4,00 GiB (4294967296 bytes) on gr01/lv_linear...
resize2fs /dev/gr01/lv_linear
resize2fs 1.47.2 (1-Jan-2025)
Filesystem at /dev/gr01/lv_linear is mounted on /mnt/vol1; on-line resizing required
old_desc_blocks = 1, new_desc_blocks = 1
The filesystem on /dev/gr01/lv_linear is now 1048576 (4k) blocks long.
resize2fs done
  Extended file system ext4 on gr01/lv_linear.
  Logical volume gr01/lv_linear successfully resized.
```
СОСТОЯНИЕ ПОСЛЕ РАСШИРЕНИЯ
```
# lsblk
NAME                        MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS
sda                           8:0    0   20G  0 disk 
├─sda1                        8:1    0 18,9G  0 part /
├─sda2                        8:2    0    1K  0 part 
└─sda5                        8:5    0  1,1G  0 part [SWAP]
sdb                           8:16   0    2G  0 disk 
└─sdb1                        8:17   0    2G  0 part 
sdc                           8:32   0    2G  0 disk 
└─sdc1                        8:33   0    2G  0 part 
  └─gr01-lv_linear          254:0    0    4G  0 lvm  /mnt/vol1
sdd                           8:48   0    2G  0 disk 
└─sdd1                        8:49   0    2G  0 part 
  └─gr01-lv_linear          254:0    0    4G  0 lvm  /mnt/vol1
sde                           8:64   0    2G  0 disk 
└─sde1                        8:65   0    2G  0 part 
  └─gr02-lv_stripe          254:1    0    4G  0 lvm  /mnt/vol2
sdf                           8:80   0    2G  0 disk 
└─sdf1                        8:81   0    2G  0 part 
  └─gr02-lv_stripe          254:1    0    4G  0 lvm  /mnt/vol2
sdg                           8:96   0    2G  0 disk 
└─sdg1                        8:97   0    2G  0 part 
  ├─gr03-lv_mirror_rmeta_0  254:2    0    4M  0 lvm  
  │ └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
  └─gr03-lv_mirror_rimage_0 254:3    0    1G  0 lvm  
    └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
sdh                           8:112  0    2G  0 disk 
└─sdh1                        8:113  0    2G  0 part 
  ├─gr03-lv_mirror_rmeta_1  254:4    0    4M  0 lvm  
  │ └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
  └─gr03-lv_mirror_rimage_1 254:5    0    1G  0 lvm  
    └─gr03-lv_mirror        254:6    0    1G  0 lvm  /mnt/vol3
sdi                           8:128  0    2G  0 disk 
└─sdi1                        8:129  0    2G  0 part 
  └─gr01-lv_linear          254:0    0    4G  0 lvm  /mnt/vol1
sr0                          11:0    1 1024M  1 rom  

# lvs
  LV        VG   Attr       LSize Pool Origin Data%  Meta%  Move Log Cpy%Sync Convert
  lv_linear gr01 -wi-ao---- 4,00g                                                    
  lv_stripe gr02 -wi-ao---- 3,99g                                                    
  lv_mirror gr03 rwi-aor--- 1,00g                                    100,00          

# df -h /mnt/vol1
Файловая система           Размер Использовано  Дост Использовано% Смонтировано в
/dev/mapper/gr01-lv_linear   3,9G         792K  3,7G            1% /mnt/vol1

# Запись данных для Части 6
# echo "line1" | tee -a /mnt/vol1/lab4.txt
line1
# echo "line2" | tee -a /mnt/vol1/lab4.txt
line2
# cat /mnt/vol1/lab4.txt
line1
line2
# vgs gr01
  VG   #PV #LV #SN Attr   VSize  VFree 
  gr01   3   1   0 wz--n- <5,99g <1,99g
```
