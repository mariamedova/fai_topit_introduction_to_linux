Артефакт 5.1. Настройка /etc/fstab
```
# cp /etc/fstab /etc/fstab.bak
# В конец /etc/fstab добавлены строки:
/dev/mapper/gr01-lv_linear /mnt/vol1 ext4 defaults,nofail 0 0
/dev/mapper/gr02-lv_stripe /mnt/vol2 ext4 defaults,nofail 0 0
/dev/mapper/gr03-lv_mirror /mnt/vol3 ext4 defaults,nofail 0 0
```
Артефакт 5.2. Проверка монтирования без перезагрузки
```
# umount /mnt/vol1 /mnt/vol2 /mnt/vol3
# mount -a
mount: (hint) your fstab has been modified, but systemd still uses
       the old version; use 'systemctl daemon-reload' to reload.

# findmnt --verify
/media/cdrom0
   [W] cannot detect on-disk filesystem type (Носитель не найден)
   [W] your fstab has been modified, but systemd still uses the old version;
       use 'systemctl daemon-reload' to reload.

# systemctl daemon-reload
# reboot
```
Артефакт 5.3. Проверка автоматического монтирования после перезагрузки
```
# df -h
Файловая система           Размер Использовано  Дост Использовано% Смонтировано в
udev                        949M            0  949M            0% /dev
tmpfs                       198M         1,4M  197M            1% /run
/dev/sda1                    19G         6,7G   11G           39% /
tmpfs                       987M          12K  987M            1% /dev/shm
tmpfs                       5,0M            0  5,0M            0% /run/lock
tmpfs                       987M          16K  987M            1% /tmp
/dev/mapper/gr02-lv_stripe  3,9G         1,1M  3,7G            1% /mnt/vol2
/dev/mapper/gr03-lv_mirror  974M         280K  906M            1% /mnt/vol3
/dev/mapper/gr01-lv_linear  3,9G         796K  3,7G            1% /mnt/vol1
tmpfs                       987M          16K  987M            1% /run/user/1000
tmpfs                       198M          56K  198M            1% /run/user/0
```
