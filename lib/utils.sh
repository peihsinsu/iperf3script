#!/usr/bin/env bash
# utils.sh - 工具函數庫
# 提供日誌、錯誤處理、參數驗證等通用功能

set -euo pipefail

# 顏色定義
readonly COLOR_RED='\033[0;31m'
readonly COLOR_GREEN='\033[0;32m'
readonly COLOR_YELLOW='\033[0;33m'
readonly COLOR_BLUE='\033[0;34m'
readonly COLOR_NC='\033[0m' # No Color

# 日誌級別
readonly LOG_LEVEL_DEBUG=0
readonly LOG_LEVEL_INFO=1
readonly LOG_LEVEL_WARN=2
readonly LOG_LEVEL_ERROR=3

# 預設日誌級別
LOG_LEVEL=${LOG_LEVEL:-$LOG_LEVEL_INFO}
LOG_FILE=${LOG_FILE:-""}

# 取得當前時間戳
get_timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

# 日誌函數 - DEBUG
log_debug() {
    local message="$1"
    if [ "$LOG_LEVEL" -le "$LOG_LEVEL_DEBUG" ]; then
        local timestamp
        timestamp=$(get_timestamp)
        echo -e "${COLOR_BLUE}[DEBUG]${COLOR_NC} [${timestamp}] ${message}"
        if [ -n "$LOG_FILE" ]; then
            echo "[DEBUG] [${timestamp}] ${message}" >> "$LOG_FILE"
        fi
    fi
}

# 日誌函數 - INFO
log_info() {
    local message="$1"
    if [ "$LOG_LEVEL" -le "$LOG_LEVEL_INFO" ]; then
        local timestamp
        timestamp=$(get_timestamp)
        echo -e "${COLOR_GREEN}[INFO]${COLOR_NC} [${timestamp}] ${message}"
        if [ -n "$LOG_FILE" ]; then
            echo "[INFO] [${timestamp}] ${message}" >> "$LOG_FILE"
        fi
    fi
}

# 日誌函數 - WARN
log_warn() {
    local message="$1"
    if [ "$LOG_LEVEL" -le "$LOG_LEVEL_WARN" ]; then
        local timestamp
        timestamp=$(get_timestamp)
        echo -e "${COLOR_YELLOW}[WARN]${COLOR_NC} [${timestamp}] ${message}" >&2
        if [ -n "$LOG_FILE" ]; then
            echo "[WARN] [${timestamp}] ${message}" >> "$LOG_FILE"
        fi
    fi
}

# 日誌函數 - ERROR
log_error() {
    local message="$1"
    local timestamp
    timestamp=$(get_timestamp)
    echo -e "${COLOR_RED}[ERROR]${COLOR_NC} [${timestamp}] ${message}" >&2
    if [ -n "$LOG_FILE" ]; then
        echo "[ERROR] [${timestamp}] ${message}" >> "$LOG_FILE"
    fi
}

# 錯誤處理並退出
die() {
    log_error "$1"
    exit "${2:-1}"
}

# 檢查指令是否存在
check_command() {
    local cmd="$1"
    if ! command -v "$cmd" >/dev/null 2>&1; then
        return 1
    fi
    return 0
}

# 檢查必要的依賴工具
check_dependencies() {
    local missing_deps=()
    local required_deps=("bc" "awk")

    log_debug "檢查必要依賴工具..."

    for dep in "${required_deps[@]}"; do
        if ! check_command "$dep"; then
            missing_deps+=("$dep")
            log_error "缺少必要工具: $dep"
        fi
    done

    # 檢查至少有一個測試工具
    if ! check_command "iperf3" && ! check_command "curl" && ! check_command "wget"; then
        log_error "缺少測試工具: 請安裝 iperf3, curl 或 wget 其中之一"
        missing_deps+=("iperf3/curl/wget")
    fi

    if [ ${#missing_deps[@]} -gt 0 ]; then
        log_error "缺少以下依賴工具: ${missing_deps[*]}"
        return 1
    fi

    log_debug "所有依賴工具檢查通過"
    return 0
}

# 驗證數字
validate_number() {
    local value="$1"
    local name="$2"
    local min="${3:-1}"
    local max="${4:-999999}"

    if ! [[ "$value" =~ ^[0-9]+$ ]]; then
        die "$name 必須是數字: $value"
    fi

    if [ "$value" -lt "$min" ] || [ "$value" -gt "$max" ]; then
        die "$name 必須在 $min 到 $max 之間: $value"
    fi
}

# 驗證檔案存在
validate_file_exists() {
    local file="$1"
    local name="$2"

    if [ ! -f "$file" ]; then
        die "$name 檔案不存在: $file"
    fi
}

# 驗證目錄存在，不存在則建立
ensure_directory() {
    local dir="$1"

    if [ ! -d "$dir" ]; then
        log_debug "建立目錄: $dir"
        mkdir -p "$dir" || die "無法建立目錄: $dir"
    fi
}

# 驗證目錄可寫
validate_directory_writable() {
    local dir="$1"
    local name="$2"

    if [ ! -d "$dir" ]; then
        die "$name 目錄不存在: $dir"
    fi

    if [ ! -w "$dir" ]; then
        die "$name 目錄無寫入權限: $dir"
    fi
}

# 清理暫存檔案
cleanup_temp_files() {
    local pattern="$1"
    log_debug "清理暫存檔案: $pattern"
    rm -f "$pattern" 2>/dev/null || true
}

# 信號處理設定
setup_trap() {
    local cleanup_function="$1"
    trap "$cleanup_function" INT TERM EXIT
    log_debug "已設定信號處理: $cleanup_function"
}

# 取得檔案行數
get_file_lines() {
    local file="$1"
    if [ -f "$file" ]; then
        wc -l < "$file" | tr -d ' '
    else
        echo "0"
    fi
}

# 檢查程序是否運行
is_process_running() {
    local pid="$1"
    if ps -p "$pid" > /dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# 等待程序完成
wait_for_process() {
    local pid="$1"
    local timeout="${2:-300}" # 預設 300 秒
    local elapsed=0

    while is_process_running "$pid"; do
        if [ "$elapsed" -ge "$timeout" ]; then
            log_warn "程序 $pid 等待逾時 (${timeout}s)"
            return 1
        fi
        sleep 1
        ((elapsed++))
    done

    return 0
}

# 格式化位元組大小
format_bytes() {
    local bytes="$1"
    local units=("B" "KB" "MB" "GB" "TB")
    local unit_index=0
    local size="$bytes"

    while (( $(echo "$size >= 1024" | bc -l) )) && [ $unit_index -lt ${#units[@]} ]; do
        size=$(echo "scale=2; $size / 1024" | bc)
        ((unit_index++))
    done

    echo "${size} ${units[$unit_index]}"
}

# 格式化速率（bits per second）
format_speed() {
    local bits_per_sec="$1"
    local units=("bps" "Kbps" "Mbps" "Gbps")
    local unit_index=0
    local speed="$bits_per_sec"

    while (( $(echo "$speed >= 1000" | bc -l) )) && [ $unit_index -lt ${#units[@]} ]; do
        speed=$(echo "scale=2; $speed / 1000" | bc)
        ((unit_index++))
    done

    echo "${speed} ${units[$unit_index]}"
}

# 計算平均值
calculate_average() {
    local sum=0
    local count=0

    for value in "$@"; do
        sum=$(echo "$sum + $value" | bc)
        ((count++))
    done

    if [ "$count" -eq 0 ]; then
        echo "0"
    else
        echo "scale=2; $sum / $count" | bc
    fi
}

# 計算最大值
calculate_max() {
    local max=""

    for value in "$@"; do
        if [ -z "$max" ] || (( $(echo "$value > $max" | bc -l) )); then
            max="$value"
        fi
    done

    echo "${max:-0}"
}

# 計算最小值
calculate_min() {
    local min=""

    for value in "$@"; do
        if [ -z "$min" ] || (( $(echo "$value < $min" | bc -l) )); then
            min="$value"
        fi
    done

    echo "${min:-0}"
}

# 顯示進度條
show_progress() {
    local current="$1"
    local total="$2"
    local width=50

    local percentage
    percentage=$(echo "scale=0; ($current * 100) / $total" | bc)

    local filled
    filled=$(echo "scale=0; ($width * $current) / $total" | bc)

    local empty=$((width - filled))

    printf "\r["
    printf "%${filled}s" | tr ' ' '='
    printf "%${empty}s" | tr ' ' ' '
    printf "] %d%%" "$percentage"
}

# 解析配置檔案（簡單的 key=value 格式）
parse_config() {
    local config_file="$1"

    if [ ! -f "$config_file" ]; then
        log_warn "配置檔案不存在: $config_file"
        return 1
    fi

    log_debug "載入配置檔案: $config_file"

    # 載入配置（忽略註解和空行）
    while IFS='=' read -r key value; do
        # 跳過註解和空行
        [[ "$key" =~ ^#.*$ ]] && continue
        [[ -z "$key" ]] && continue

        # 移除前後空白
        key=$(echo "$key" | xargs)
        value=$(echo "$value" | xargs)

        # 移除引號
        value="${value%\"}"
        value="${value#\"}"
        value="${value%\'}"
        value="${value#\'}"

        # 匯出變數
        export "$key=$value"
        log_debug "載入配置: $key=$value"
    done < "$config_file"
}

# 取得系統資訊
get_system_info() {
    log_info "系統資訊:"
    log_info "  作業系統: $(uname -s)"
    log_info "  核心版本: $(uname -r)"
    log_info "  主機名稱: $(hostname)"

    if [ -f /proc/cpuinfo ]; then
        local cpu_count
        cpu_count=$(grep -c ^processor /proc/cpuinfo)
        log_info "  CPU 核心數: $cpu_count"
    fi

    if [ -f /proc/meminfo ]; then
        local mem_total
        mem_total=$(grep MemTotal /proc/meminfo | awk '{print $2}')
        log_info "  記憶體總量: $(format_bytes $((mem_total * 1024)))"
    fi
}

# 產生唯一 ID
generate_id() {
    date +%s%N | md5sum | head -c 8
}

# 確認使用者輸入（yes/no）
confirm() {
    local prompt="$1"
    local response

    while true; do
        read -r -p "$prompt [y/n]: " response
        case "$response" in
            [Yy]* ) return 0;;
            [Nn]* ) return 1;;
            * ) echo "請輸入 y 或 n";;
        esac
    done
}

# ==========================================
# 日誌管理功能
# ==========================================

# 設定日誌檔案
setup_log_file() {
    local log_file="$1"
    local log_dir
    log_dir=$(dirname "$log_file")

    # 確保日誌目錄存在
    ensure_directory "$log_dir"

    # 設定全域日誌檔案
    export LOG_FILE="$log_file"

    log_debug "日誌檔案: $log_file"
}

# 輪替日誌檔案
rotate_log_file() {
    local log_file="${1:-$LOG_FILE}"
    local max_size="${2:-10485760}"  # 預設 10MB

    if [ ! -f "$log_file" ]; then
        return 0
    fi

    # 檢查檔案大小
    local file_size
    file_size=$(stat -f%z "$log_file" 2>/dev/null || stat -c%s "$log_file" 2>/dev/null || echo "0")

    if [ "$file_size" -gt "$max_size" ]; then
        log_debug "輪替日誌檔案: $log_file (大小: $(format_bytes $file_size))"

        # 保留最近 5 個日誌
        for i in {4..1}; do
            if [ -f "${log_file}.${i}" ]; then
                mv "${log_file}.${i}" "${log_file}.$((i+1))"
            fi
        done

        # 移動當前日誌
        mv "$log_file" "${log_file}.1"

        # 建立新日誌
        touch "$log_file"

        log_info "日誌已輪替"
    fi
}

# 清理舊日誌
cleanup_old_logs() {
    local log_dir="${1:-./logs}"
    local retention_days="${2:-${LOG_RETENTION_DAYS:-7}}"

    log_debug "清理 $retention_days 天前的日誌..."

    # 尋找並刪除舊日誌
    find "$log_dir" -name "*.log" -mtime "+${retention_days}" -delete 2>/dev/null || true
    find "$log_dir" -name "*.log.*" -mtime "+${retention_days}" -delete 2>/dev/null || true

    log_debug "舊日誌清理完成"
}

# 壓縮舊日誌
compress_old_logs() {
    local log_dir="${1:-./logs}"
    local days_before_compress="${2:-1}"

    log_debug "壓縮舊日誌..."

    # 尋找舊日誌並壓縮
    find "$log_dir" -name "*.log.*" -mtime "+${days_before_compress}" ! -name "*.gz" -exec gzip {} \; 2>/dev/null || true

    log_debug "日誌壓縮完成"
}

# 匯出函數供其他腳本使用
export -f get_timestamp
export -f log_debug log_info log_warn log_error die
export -f check_command check_dependencies
export -f validate_number validate_file_exists
export -f ensure_directory validate_directory_writable
export -f cleanup_temp_files setup_trap
export -f is_process_running wait_for_process
export -f format_bytes format_speed
export -f calculate_average calculate_max calculate_min
export -f show_progress parse_config
export -f get_system_info generate_id confirm
export -f setup_log_file rotate_log_file cleanup_old_logs compress_old_logs
