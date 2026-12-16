#!/bin/bash
export LC_ALL=C
# ==========================================
# ИНИЦИАЛИЗАЦИЯ ПЕРЕМЕННЫХ
# ==========================================
REPORT_DIR="PASSPORT"
RAW_DIR="$REPORT_DIR/raw"
LOG_FILE="$REPORT_DIR/run.log"
REPORT_FILE="$REPORT_DIR/inventory.txt"
SUDO=""

# ==========================================
# ФУНКЦИИ
# ==========================================

die() { echo "ОШИБКА: $1" >&2; exit 1; }

usage() {
    echo "Использование: $0 [-h] [путь_к_отчету]"
    echo "  -h          Показать эту справку"
    echo "  [путь]      Путь к файлу отчета (по умолчанию: $REPORT_FILE)"
    exit 0
}

# Очистка временных файлов (вызывается автоматически при выходе)
cleanup() {
    find "$RAW_DIR" -name "*.tmp" -delete 2>/dev/null
}

# Проверка прав
check_privileges() {
    if [ "$(id -u)" -eq 0 ]; then
        SUDO=""
    else
        if sudo -n true 2>/dev/null; then
            SUDO="sudo"
        else
            die "Скрипт требует прав root или рабочего sudo. Запустите через sudo."
        fi
    fi
}

# Проверка наличия утилиты
check_tool() {
    local tool=$1
    local package=$2
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ВНИМАНИЕ: Утилита '$tool' не найдена. Установите пакет '$package'" >&2
        return 1
    fi
    return 0
}

# Запись раздела в отчет
write_section() {
    local title=$1
    local content_file=$2
    {
        echo ""
        echo "--- $title ---"
        cat "$content_file" 2>/dev/null
    } >> "$REPORT_FILE"
}

# Логирование запуска
log_run() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [v4] Запуск скрипта. Отчет: $REPORT_FILE" >> "$LOG_FILE"
}

# Старая функция log (оставим для совместимости с v2)
log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"; }

# ==========================================
# ОБРАБОТКА АРГУМЕНТОВ И ПРОВЕРКИ
# ==========================================
trap cleanup EXIT INT TERM

while getopts "h" opt; do
  case $opt in
    h) usage ;;
    *) usage ;;
  esac
done
shift $((OPTIND-1))

# Если передан свой путь к отчету
if [ -n "$1" ]; then
    REPORT_FILE="$1"
fi

check_privileges
mkdir -p "$RAW_DIR"
mkdir -p "$(dirname "$REPORT_FILE")"
touch "$LOG_FILE"

log_run
log "Начало сбора данных (v4)"

# ==========================================
# 1. СБОР СЫРЫХ ДАННЫХ
# ==========================================

# --- Базовые данные из v2 ---
uname -a                > "$RAW_DIR/uname.tmp" 2>/dev/null
uname -r                > "$RAW_DIR/kernel_release.tmp" 2>/dev/null
uname -m                > "$RAW_DIR/arch.tmp" 2>/dev/null
cat /etc/os-release     > "$RAW_DIR/os_release.tmp" 2>/dev/null
lscpu                   > "$RAW_DIR/lscpu.tmp" 2>/dev/null
cat /proc/meminfo       > "$RAW_DIR/meminfo.tmp" 2>/dev/null
$SUDO dmidecode -t baseboard  > "$RAW_DIR/dmi_board.tmp" 2>/dev/null
$SUDO dmidecode -t bios       > "$RAW_DIR/dmi_bios.tmp" 2>/dev/null
if command -v lspci &>/dev/null; then
    lspci               > "$RAW_DIR/lspci.tmp" 2>/dev/null
else
    log "ВНИМАНИЕ: lspci не установлена. Установите пакет pciutils: apt install pciutils"
fi

# --- Данные из v3 ---
# 1. Пользователи
echo -e "Имя | UID | Группы | Последний вход | Смена пароля" > "$RAW_DIR/users.tmp"
getent passwd | awk -F: '($3 >= 1000 && $3 != 65534) || $3 == 0 {print $1}' | while read -r user; do
    uid=$(id -u "$user")
    groups=$(id -nG "$user" | tr ' ' ',')
    pass_change=$($SUDO LC_ALL=C chage -l "$user" 2>/dev/null | grep -i "Last password change" | cut -d: -f2 | xargs)
    [ -z "$pass_change" ] && pass_change="Нет данных"
    if command -v lastlog2 >/dev/null 2>&1; then
        last_login=$($SUDO lastlog2 -u "$user" 2>/dev/null | tail -n 1 | awk '{$1=""; print $0}' | xargs)
        [ -z "$last_login" ] || [[ "$last_login" == *"Never"* ]] && last_login="Нет данных"
    else
        last_login="lastlog2 не установлена"
    fi
    echo "$user | $uid | $groups | $last_login | $pass_change" >> "$RAW_DIR/users.tmp"
done

# 2. Параметры SSH
$SUDO sshd -T 2>/dev/null | grep -E "^(permitrootlogin|port|logingracetime|maxauthtries|passwordauthentication|pubkeyauthentication) " > "$RAW_DIR/sshd.tmp"

# 3. Топ-5 процессов
ps -eo pid,ppid,user,pmem,cmd --sort=-pmem | head -n 6 > "$RAW_DIR/top.tmp"

# 4. Подозрительные учетки
echo "Пользователи с пустым паролем:" > "$RAW_DIR/suspicious.tmp"
$SUDO awk -F: '$2 == "" {print $1}' /etc/shadow >> "$RAW_DIR/suspicious.tmp" 2>/dev/null
echo "" >> "$RAW_DIR/suspicious.tmp"
echo "Пользователи с UID 0 (кроме root):" >> "$RAW_DIR/suspicious.tmp"
awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd >> "$RAW_DIR/suspicious.tmp" 2>/dev/null
if [ $(wc -l < "$RAW_DIR/suspicious.tmp") -le 4 ]; then
    echo "Подозрительных записей не обнаружено." >> "$RAW_DIR/suspicious.tmp"
fi

# 5. Файлы с SUID
find /usr/bin /usr/sbin -type f -perm -4000 -exec ls -l {} \; 2>/dev/null > "$RAW_DIR/suid.tmp"


# --- НОВЫЕ ДАННЫЕ ИЗ v4 ---

# 6. Диски
lsblk -dn -e7 -o NAME,TYPE | awk '$2=="disk"{print $1}' > "$RAW_DIR/disk_names.tmp"
echo -e "| Диск | Объём | Сектор, байт | Секторов | Модель |" > "$RAW_DIR/disks.tmp"
echo -e "|---|---:|---:|---:|---|" >> "$RAW_DIR/disks.tmp"
while read -r name; do
    dev="/dev/$name"
    size=$(lsblk -dn -o SIZE "$dev" | xargs)
    ss=$($SUDO blockdev --getss "$dev" 2>/dev/null || echo "—")
    sz=$($SUDO blockdev --getsz "$dev" 2>/dev/null || echo "—")
    model=$(lsblk -dn -o MODEL "$dev" | xargs)
    [ -z "$model" ] && model="—"
    echo "| $dev | $size | $ss | $sz | $model |" >> "$RAW_DIR/disks.tmp"
done < "$RAW_DIR/disk_names.tmp"

# 7. Разделы
lsblk -ln -o NAME,TYPE,PKNAME,SIZE,PARTUUID > "$RAW_DIR/parts_raw.tmp"
echo -e "| Раздел | Диск | Размер | Таблица | PARTUUID |" > "$RAW_DIR/parts.tmp"
echo -e "|---|---|---:|---|---|" >> "$RAW_DIR/parts.tmp"
while read -r name type parent size partuuid; do
    [ "$type" != "part" ] && continue
    ptt=$(lsblk -dn -o PTTYPE "/dev/$parent" 2>/dev/null | xargs)
    [ -z "$ptt" ] && ptt="—"
    [ -z "$partuuid" ] && partuuid="—"
    echo "| /dev/$name | /dev/$parent | $size | $ptt | $partuuid |" >> "$RAW_DIR/parts.tmp"
done < "$RAW_DIR/parts_raw.tmp"

# 8. Файловые системы
echo -e "| Устройство | Тип | UUID | Метка | Размер | Занято |" > "$RAW_DIR/fs.tmp"
echo -e "|---|---|---|---|---:|---|" >> "$RAW_DIR/fs.tmp"
lsblk -ln -o PATH,FSTYPE,UUID,LABEL,SIZE,MOUNTPOINT | awk '$2!=""' | while read -r path fstype uuid label size mp; do
    [ -z "$uuid" ] && uuid="—"
    [ -z "$label" ] && label="—"
    if [ -n "$mp" ] && [ "$mp" != "-" ]; then
        used=$(df -hT --output=used,pcent "$mp" 2>/dev/null | tail -1 | awk '{print $1" ("$2")"}')
    else
        used="—"
    fi
    [ -z "$used" ] && used="—"
    echo "| $path | $fstype | $uuid | $label | $size | $used |" >> "$RAW_DIR/fs.tmp"
done

# 9. Точки монтирования
echo -e "| Источник | Точка | Тип | Опции |" > "$RAW_DIR/mounts.tmp"
echo -e "|---|---|---|---|" >> "$RAW_DIR/mounts.tmp"
findmnt -rn -o SOURCE,TARGET,FSTYPE,OPTIONS | while read -r source target fstype options; do
    case "$fstype" in
        ext4|xfs|btrfs|vfat|ntfs|fuseblk) ;;
        *) continue ;;
    esac
    echo "| $source | $target | $fstype | $options |" >> "$RAW_DIR/mounts.tmp"
done

# Сверка с fstab
echo -e "\n### Записи /etc/fstab без смонтированной ФС\n" > "$RAW_DIR/fstab_check.tmp"
while read -r dev mnt fstype opts dump pass; do
    case "$dev" in \#*|"") continue ;; esac
    if ! findmnt -rn -o TARGET "$mnt" >/dev/null 2>&1; then
        echo "- \`$mnt\` ($dev) не смонтирована" >> "$RAW_DIR/fstab_check.tmp"
    fi
done < /etc/fstab

# 10. LVM
if [ -d /dev/mapper ] && [ -n "$(ls -A /dev/mapper 2>/dev/null | grep -v control)" ]; then
    echo "### PV" > "$RAW_DIR/lvm.tmp"
    echo "" >> "$RAW_DIR/lvm.tmp"
    echo "| PV | VG | Размер | Свободно |" >> "$RAW_DIR/lvm.tmp"
    echo "|---|---|---:|---:|" >> "$RAW_DIR/lvm.tmp"
    $SUDO pvs --noheadings -o pv_name,vg_name,pv_size,pv_free | awk '{printf "| %s | %s | %s | %s |\n",$1,($2==""?"—":$2),$3,$4}' >> "$RAW_DIR/lvm.tmp"

    echo "" >> "$RAW_DIR/lvm.tmp"
    echo "### VG" >> "$RAW_DIR/lvm.tmp"
    echo "" >> "$RAW_DIR/lvm.tmp"
    echo "| VG | PV | LV | Размер | Свободно |" >> "$RAW_DIR/lvm.tmp"
    echo "|---|---:|---:|---:|---:|" >> "$RAW_DIR/lvm.tmp"
    $SUDO vgs --noheadings -o vg_name,pv_count,lv_count,vg_size,vg_free | awk '{printf "| %s | %s | %s | %s | %s |\n",$1,$2,$3,$4,$5}' >> "$RAW_DIR/lvm.tmp"

    echo "" >> "$RAW_DIR/lvm.tmp"
    echo "### LV" >> "$RAW_DIR/lvm.tmp"
    echo "" >> "$RAW_DIR/lvm.tmp"
    echo "| LV | VG | Размер | Атрибуты | Устройства |" >> "$RAW_DIR/lvm.tmp"
    echo "|---|---|---:|---|---|" >> "$RAW_DIR/lvm.tmp"
    $SUDO lvs -a --noheadings -o lv_name,vg_name,lv_size,lv_attr,devices | awk '{printf "| %s | %s | %s | %s | %s |\n",$1,$2,$3,$4,$5}' >> "$RAW_DIR/lvm.tmp"
else
    echo "LVM не используется." > "$RAW_DIR/lvm.tmp"
fi


# 11. Docker
if ! command -v docker >/dev/null 2>&1; then
    echo "Docker не установлен." > "$RAW_DIR/docker.tmp"
elif ! $SUDO systemctl is-active --quiet docker 2>/dev/null; then
    echo "Docker установлен, служба не запущена." > "$RAW_DIR/docker.tmp"
else
    {
        echo "--- Версии Docker ---"
        echo "Клиент: $($SUDO docker version --format '{{.Client.Version}}' 2>/dev/null || echo '—')"
        echo "Сервер: $($SUDO docker version --format '{{.Server.Version}}' 2>/dev/null || echo '—')"
        echo ""

        echo "--- Образы ---"
        imgs=$($SUDO docker images --format '{{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}' 2>/dev/null)
        if [ -n "$imgs" ]; then
            echo "| Репозиторий | Тег | ID | Размер |"
            echo "|---|---|---|---|"
            echo "$imgs" | awk -F'\t' '{printf "| %s | %s | %s | %s |\n", $1, $2, $3, $4}'
        else
            echo "Образов нет."
        fi
        echo ""

        echo "--- Запущенные контейнеры ---"
        conts=$($SUDO docker ps --format '{{.ID}}\t{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}' 2>/dev/null)
        if [ -n "$conts" ]; then
            echo "| ID | Имя | Образ | Статус | Порты |"
            echo "|---|---|---|---|---|"
            echo "$conts" | awk -F'\t' '{printf "| %s | %s | %s | %s | %s |\n", $1, $2, $3, $4, $5}'
        else
            echo "Запущенных контейнеров нет."
        fi
    } > "$RAW_DIR/docker.tmp"
fi

# ==========================================
# 2. ФОРМИРОВАНИЕ ИТОГОВОГО ОТЧЁТА
# ==========================================
log "Формирование отчёта"

# Создаем отчет с базовой информацией (из v2)
{
    echo "=========================================="
    echo "  ДИАГНОСТИЧЕСКИЙ ПАСПОРТ СИСТЕМЫ (v4)"
    echo "=========================================="
    echo ""

    echo "--- ЯДРО ---"
    echo "Версия ядра: $(cat "$RAW_DIR/kernel_release.tmp" 2>/dev/null)"
    echo "Архитектура: $(cat "$RAW_DIR/arch.tmp" 2>/dev/null)"
    echo "Полная информация: $(cat "$RAW_DIR/uname.tmp" 2>/dev/null)"
    echo ""

    echo "--- ОПЕРАЦИОННАЯ СИСТЕМА ---"
    grep -E '^(PRETTY_NAME|VERSION)=' "$RAW_DIR/os_release.tmp" 2>/dev/null | sed 's/"//g'
    echo ""

    echo "--- ПРОЦЕССОР ---"
    echo "Модель: $(grep 'Model name' "$RAW_DIR/lscpu.tmp" 2>/dev/null | sed 's/Model name:[[:space:]]*//')"
    echo "Частота: $(grep 'CPU MHz' "$RAW_DIR/lscpu.tmp" 2>/dev/null | sed 's/CPU MHz:[[:space:]]*//') МГц"
    echo "Логических ядер: $(grep '^CPU(s):' "$RAW_DIR/lscpu.tmp" 2>/dev/null | awk '{print $2}')"
    echo "Кэш L3:  $(grep 'L3 cache' "$RAW_DIR/lscpu.tmp" 2>/dev/null | sed 's/L3 cache:[[:space:]]*//')"
    echo ""

    echo "--- ПАМЯТЬ ---"
    echo "Объём: $(grep 'MemTotal' "$RAW_DIR/meminfo.tmp" 2>/dev/null | awk '{print $2/1024 " МБ"}')"
    echo ""
} > "$REPORT_FILE" 2>/dev/null

# Добавляем новые разделы (v3)
write_section "ПОЛЬЗОВАТЕЛИ" "$RAW_DIR/users.tmp"
write_section "ПАРАМЕТРЫ SSHD" "$RAW_DIR/sshd.tmp"
write_section "ТОП-5 ПРОЦЕССОВ ПО ПАМЯТИ" "$RAW_DIR/top.tmp"
write_section "ПОДОЗРИТЕЛЬНЫЕ УЧЕТНЫЕ ЗАПИСИ" "$RAW_DIR/suspicious.tmp"
write_section "ФАЙЛЫ С SUID" "$RAW_DIR/suid.tmp"

# Добавляем новые разделы (v4)
write_section "ДИСКИ" "$RAW_DIR/disks.tmp"
write_section "РАЗДЕЛЫ" "$RAW_DIR/parts.tmp"
write_section "ФАЙЛОВЫЕ СИСТЕМЫ" "$RAW_DIR/fs.tmp"
write_section "ТОЧКИ МОНТИРОВАНИЯ" "$RAW_DIR/mounts.tmp"
write_section "ПРОВЕРКА /ETC/FSTAB" "$RAW_DIR/fstab_check.tmp"
write_section "LVM" "$RAW_DIR/lvm.tmp"
write_section "DOCKER" "$RAW_DIR/docker.tmp"

echo "" >> "$REPORT_FILE"
echo "==========================================" >> "$REPORT_FILE"
echo "Отчёт сформирован: $(date)" >> "$REPORT_FILE"
echo "==========================================" >> "$REPORT_FILE"

log "Отчёт записан: $REPORT_FILE"
log "Завершение работы"
