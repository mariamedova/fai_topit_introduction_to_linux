# Сценарий А. Авария диска в зеркале
# Артефакт 6А.1. Исходные данные и диагностика после удаления диска

Создан файл на зеркале:
```
echo "Важные данные, которые нельзя потерять!" > /mnt/vol3/mirror.txt
```
После выключения ВМ диск d6 был удалён, добавлен новый диск d8 (2 ГБ), ВМ запущена.
В системе новый диск получил имя /dev/sdh.
```
# pvs
  WARNING: Couldn't find device with uuid 3qlj7v-y0sg-BcOJ-Yq5w-E3zW-WaUu-XyleC8.
  WARNING: VG gr03 is missing PV 3qlj7v-y0sg-BcOJ-Yq5w-E3zW-WaUu-XyleC8 (last written to /dev/sdg1).
  PV         VG   Fmt  Attr PSize   PFree  
  /dev/sdb1  gr01 lvm2 a--   <2,00g  <1,99g
  /dev/sdc1  gr01 lvm2 a--   <2,00g       0
  /dev/sdd1  gr01 lvm2 a--   <2,00g       0
  /dev/sde1  gr02 lvm2 a--   <2,00g       0
  /dev/sdf1  gr02 lvm2 a--   <2,00g       0
  /dev/sdg1  gr03 lvm2 a--   <2,00g 1016,00m
  [unknown]  gr03 lvm2 a-m   <2,00g 1016,00m

# lvs -a -o+devices
  WARNING: Couldn't find device with uuid 3qlj7v-y0sg-BcOJ-Yq5w-E3zW-WaUu-XyleC8.
  WARNING: VG gr03 is missing PV 3qlj7v-y0sg-BcOJ-Yq5w-E3zW-WaUu-XyleC8 (last written to /dev/sdg1).
  LV                   VG   Attr       LSize Pool Origin Data% Meta% Move Log Cpy%Sync Convert Devices                                    
  lv_linear            gr01 -wi-ao---- 4,00g                                                             /dev/sdc1(0)                                
  lv_linear            gr01 -wi-ao---- 4,00g                                                             /dev/sdd1(0)                                
  lv_linear            gr01 -wi-ao---- 4,00g                                                             /dev/sdb1(0)                                
  lv_stripe            gr02 -wi-ao---- 3,99g                                                             /dev/sde1(0),/dev/sdf1(0)                    
  lv_mirror            gr03 rwi---r-p- 1,00g                                                             lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0] gr03 Iwi---r-p- 1,00g                                                             [unknown](1)                                
  [lv_mirror_rimage_1] gr03 Iwi---r--- 1,00g                                                             /dev/sdg1(1)                                
  [lv_mirror_rmeta_0]  gr03 ewi---r-p- 4,00m                                                             [unknown](0)                                 
  [lv_mirror_rmeta_1]  gr03 ewi---r--- 4,00m                                                             /dev/sdg1(0)                                
```
# Артефакт 6А.2. Аварийная активация и доступ к данным
```
# vgchange -ay --activationmode degraded gr03
  WARNING: Couldn't find device with uuid 3qlj7v-y0sg-BcOJ-Yq5w-E3zW-WaUu-XyleC8.
  WARNING: VG gr03 is missing PV 3qlj7v-y0sg-BcOJ-Yq5w-E3zW-WaUu-XyleC8 (last written to /dev/sdg1).
  1 logical volume(s) in volume group "gr03" now active

# mount /dev/gr03/lv_mirror /mnt/vol3
# cat /mnt/vol3/mirror.txt
Важные данные, которые нельзя потерять!

# df -hT /mnt/vol3
Файловая система           Тип  Размер Использовано  Дост Использовано% Смонтировано в
/dev/mapper/gr03-lv_mirror ext4   974M         284K  906M            1% /mnt/vol3
```
# Артефакт 6А.3. Поиск нового диска и восстановление зеркала
```
# lsblk -o NAME,SIZE,TYPE | grep "2G disk"
sdb                                              2G disk
sdc                                              2G disk
sdd                                              2G disk
sde                                              2G disk
sdf                                              2G disk
sdg                                              2G disk
sdh                                              2G disk
sdi                                              2G disk

# parted -s /dev/sdh mklabel gpt mkpart primary 0% 100% set 1 lvm on
# partprobe
# pvcreate /dev/sdh1
  Physical volume "/dev/sdh1" successfully created.

# vgextend gr03 /dev/sdh1
  Volume group "gr03" successfully extended

# lvconvert --repair gr03/lv_mirror
  Attempt to replace failed RAID images (requires full device resync)? [y/n]: y
  Faulty devices in gr03/lv_mirror successfully replaced.

# vgreduce --removemissing gr03
  Wrote out consistent volume group gr03.

# lvs -a -o name,copy_percent,devices gr03
  LV                   Cpy%Sync Devices                                    
  lv_mirror            100,00   lv_mirror_rimage_0(0),lv_mirror_rimage_1(0)
  [lv_mirror_rimage_0]          /dev/sdh1(1)                               
  [lv_mirror_rimage_1]          /dev/sdg1(1)                               
  [lv_mirror_rmeta_0]           /dev/sdh1(0)                               
  [lv_mirror_rmeta_1]           /dev/sdg1(0)                               

# pvs
  PV         VG   Fmt  Attr PSize   PFree  
  /dev/sdb1  gr01 lvm2 a--   <2,00g  <1,99g
  /dev/sdc1  gr01 lvm2 a--   <2,00g       0
  /dev/sdd1  gr01 lvm2 a--   <2,00g       0
  /dev/sde1  gr02 lvm2 a--   <2,00g       0
  /dev/sdf1  gr02 lvm2 a--   <2,00g       0
  /dev/sdg1  gr03 lvm2 a--   <2,00g 1016,00m
  /dev/sdh1  gr03 lvm2 a--   <2,00g 1016,00m
```
# Сценарий Б. Снапшот активно изменяемых данных
# Артефакт 6Б.1. Запуск записи, создание и чтение снапшота

В первом терминале запущена непрерывная запись:
```
while true; do date >> /mnt/vol1/live.txt; sleep 3; done
```
Во втором терминале создан снапшот:
```
# lvcreate -s -L 1G -n snap1 /dev/gr01/lv_linear
  Logical volume "snap1" created.

# mkdir -p /mnt/snap
# mount -o ro /dev/gr01/snap1 /mnt/snap

# wc -l /mnt/snap/live.txt
33 /mnt/snap/live.txt

# tail -n 3 /mnt/snap/live.txt
Вс 13 дек 2026 19:18:16 MSK
Вс 13 дек 2026 19:18:19 MSK
Вс 13 дек 2026 19:18:22 MSK
```
# Артефакт 6Б.2. Сравнение оригинала и снапшота после остановки записи

После остановки цикла (Ctrl+C) выполнено:
```
# wc -l /mnt/vol1/live.txt /mnt/snap/live.txt
107 /mnt/vol1/live.txt
 33 /mnt/snap/live.txt
140 итого

# diff /mnt/snap/live.txt /mnt/vol1/live.txt
33a34,107
> Вс 13 дек 2026 19:18:25 MSK
> Вс 13 дек 2026 19:18:28 MSK
> Вс 13 дек 2026 19:18:31 MSK
> Вс 13 дек 2026 19:18:34 MSK
> Вс 13 дек 2026 19:18:37 MSK
> Вс 13 дек 2026 19:18:40 MSK
> Вс 13 дек 2026 19:18:43 MSK
> Вс 13 дек 2026 19:18:46 MSK
> Вс 13 дек 2026 19:18:49 MSK
> Вс 13 дек 2026 19:18:52 MSK
> Вс 13 дек 2026 19:18:55 MSK
> Вс 13 дек 2026 19:18:58 MSK
> Вс 13 дек 2026 19:19:01 MSK
> Вс 13 дек 2026 19:19:04 MSK
> Вс 13 дек 2026 19:19:07 MSK
> Вс 13 дек 2026 19:19:10 MSK
> Вс 13 дек 2026 19:19:13 MSK
...
```
Удаление снапшота:
```
# umount /mnt/snap
# lvremove -f /dev/gr01/snap1
```
