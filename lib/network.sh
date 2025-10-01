#!/usr/bin/env bash
# network.sh - 網路測試核心模組
# 提供 iperf3, curl, wget 等測試功能

set -euo pipefail

# 載入工具函數庫
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/utils.sh" 2>/dev/null || {
    echo "錯誤: 無法載入 utils.sh" >&2
    exit 1
}

# ==========================================
# iperf3 測試函數
# ==========================================

# 檢查 iperf3 是否可用
check_iperf3() {
    if ! check_command "iperf3"; then
        log_warn "iperf3 未安裝"
        return 1
    fi
    return 0
}

# 執行單次 iperf3 測試
# 參數: $1=server (host:port), $2=duration (秒), $3=output_file
run_iperf3_test() {
    local server="$1"
    local duration="${2:-10}"
    local output_file="${3:-}"

    # 解析 server (host:port)
    local host="${server%:*}"
    local port="${server##*:}"

    # 如果沒有指定端口，使用預設 5201
    if [ "$host" = "$port" ]; then
        port="5201"
    fi

    log_info "測試伺服器: $host:$port (時長: ${duration}秒)"

    # 建立暫存檔案儲存 JSON 輸出
    local temp_json
    temp_json=$(mktemp /tmp/iperf3-XXXXXX.json)

    # 執行 iperf3 測試
    local exit_code=0
    if iperf3 -c "$host" -p "$port" -t "$duration" -J > "$temp_json" 2>&1; then
        log_debug "iperf3 測試完成"
    else
        exit_code=$?
        log_error "iperf3 測試失敗 (exit code: $exit_code)"
        rm -f "$temp_json"
        return $exit_code
    fi

    # 如果指定輸出檔案，複製結果
    if [ -n "$output_file" ]; then
        cp "$temp_json" "$output_file"
        log_debug "測試結果已儲存: $output_file"
    fi

    # 解析結果
    parse_iperf3_output "$temp_json"

    # 清理暫存檔案
    rm -f "$temp_json"

    return 0
}

# 解析 iperf3 JSON 輸出
# 參數: $1=json_file
parse_iperf3_output() {
    local json_file="$1"

    if [ ! -f "$json_file" ]; then
        log_error "JSON 檔案不存在: $json_file"
        return 1
    fi

    # 檢查是否有 jq 工具
    if check_command "jq"; then
        # 使用 jq 解析
        local bits_per_second
        bits_per_second=$(jq -r '.end.sum_received.bits_per_second // .end.sum_sent.bits_per_second // 0' "$json_file" 2>/dev/null || echo "0")

        local mbps
        mbps=$(echo "scale=2; $bits_per_second / 1000000" | bc 2>/dev/null || echo "0")

        log_info "測試結果: ${mbps} Mbps"

        # 輸出結果供其他函數使用
        echo "$bits_per_second"
    else
        # 沒有 jq，使用 grep + sed 簡單解析
        log_warn "建議安裝 jq 以獲得更準確的解析"

        # 嘗試從 JSON 中提取 bits_per_second
        local bits_per_second
        bits_per_second=$(grep -o '"bits_per_second"[[:space:]]*:[[:space:]]*[0-9.]*' "$json_file" | tail -1 | grep -o '[0-9.]*' || echo "0")

        local mbps
        mbps=$(echo "scale=2; $bits_per_second / 1000000" | bc 2>/dev/null || echo "0")

        log_info "測試結果: ${mbps} Mbps (近似值)"

        echo "$bits_per_second"
    fi

    return 0
}

# ==========================================
# curl 下載測試函數
# ==========================================

# 檢查 curl 是否可用
check_curl() {
    if ! check_command "curl"; then
        log_warn "curl 未安裝"
        return 1
    fi
    return 0
}

# 執行 curl 下載測試
# 參數: $1=url, $2=duration (秒), $3=output_file
run_curl_test() {
    local url="$1"
    local duration="${2:-10}"
    local output_file="${3:-}"

    log_info "下載測試 URL: $url (時長: ${duration}秒)"

    # 建立暫存檔案
    local temp_download
    temp_download=$(mktemp /tmp/curl-download-XXXXXX)

    local temp_stats
    temp_stats=$(mktemp /tmp/curl-stats-XXXXXX)

    # 記錄開始時間
    local start_time
    start_time=$(date +%s)

    local end_time=$((start_time + duration))

    # curl 下載測試（限時）
    local bytes_downloaded=0
    local exit_code=0

    # 使用 timeout 命令限制時間
    if timeout "$duration" curl -L -s -o "$temp_download" -w "bytes:%{size_download}\nspeed:%{speed_download}\n" "$url" > "$temp_stats" 2>&1; then
        log_debug "下載完成"
    else
        exit_code=$?
        # timeout 命令被中斷（exit code 124）是正常的
        if [ $exit_code -ne 124 ]; then
            log_error "下載失敗 (exit code: $exit_code)"
            rm -f "$temp_download" "$temp_stats"
            return $exit_code
        fi
    fi

    # 計算實際下載時間
    local actual_time
    actual_time=$(($(date +%s) - start_time))

    # 取得下載的位元組數
    bytes_downloaded=$(stat -f%z "$temp_download" 2>/dev/null || stat -c%s "$temp_download" 2>/dev/null || echo "0")

    # 計算速率 (bytes per second)
    local bytes_per_sec=0
    if [ "$actual_time" -gt 0 ]; then
        bytes_per_sec=$(echo "scale=2; $bytes_downloaded / $actual_time" | bc)
    fi

    # 轉換為 bits per second
    local bits_per_sec
    bits_per_sec=$(echo "scale=0; $bytes_per_sec * 8" | bc)

    # 轉換為 Mbps
    local mbps
    mbps=$(echo "scale=2; $bits_per_sec / 1000000" | bc)

    log_info "下載: $(format_bytes $bytes_downloaded) / ${actual_time}秒"
    log_info "測試結果: ${mbps} Mbps"

    # 如果指定輸出檔案，儲存統計資訊
    if [ -n "$output_file" ]; then
        cat > "$output_file" << EOF
{
  "url": "$url",
  "duration": $actual_time,
  "bytes_downloaded": $bytes_downloaded,
  "bits_per_second": $bits_per_sec,
  "mbps": $mbps
}
EOF
        log_debug "測試結果已儲存: $output_file"
    fi

    # 清理暫存檔案
    rm -f "$temp_download" "$temp_stats"

    # 輸出 bits_per_second 供其他函數使用
    echo "$bits_per_sec"

    return 0
}

# ==========================================
# wget 下載測試函數
# ==========================================

# 檢查 wget 是否可用
check_wget() {
    if ! check_command "wget"; then
        log_warn "wget 未安裝"
        return 1
    fi
    return 0
}

# 執行 wget 下載測試
# 參數: $1=url, $2=duration (秒), $3=output_file
run_wget_test() {
    local url="$1"
    local duration="${2:-10}"
    local output_file="${3:-}"

    log_info "下載測試 URL: $url (時長: ${duration}秒)"

    # 建立暫存檔案
    local temp_download
    temp_download=$(mktemp /tmp/wget-download-XXXXXX)

    # 記錄開始時間
    local start_time
    start_time=$(date +%s)

    # wget 下載測試（限時）
    local exit_code=0

    if timeout "$duration" wget -q -O "$temp_download" "$url" 2>&1; then
        log_debug "下載完成"
    else
        exit_code=$?
        # timeout 命令被中斷（exit code 124）是正常的
        if [ $exit_code -ne 124 ]; then
            log_error "下載失敗 (exit code: $exit_code)"
            rm -f "$temp_download"
            return $exit_code
        fi
    fi

    # 計算實際下載時間
    local actual_time
    actual_time=$(($(date +%s) - start_time))

    # 取得下載的位元組數
    local bytes_downloaded
    bytes_downloaded=$(stat -f%z "$temp_download" 2>/dev/null || stat -c%s "$temp_download" 2>/dev/null || echo "0")

    # 計算速率
    local bytes_per_sec=0
    if [ "$actual_time" -gt 0 ]; then
        bytes_per_sec=$(echo "scale=2; $bytes_downloaded / $actual_time" | bc)
    fi

    local bits_per_sec
    bits_per_sec=$(echo "scale=0; $bytes_per_sec * 8" | bc)

    local mbps
    mbps=$(echo "scale=2; $bits_per_sec / 1000000" | bc)

    log_info "下載: $(format_bytes $bytes_downloaded) / ${actual_time}秒"
    log_info "測試結果: ${mbps} Mbps"

    # 儲存結果
    if [ -n "$output_file" ]; then
        cat > "$output_file" << EOF
{
  "url": "$url",
  "duration": $actual_time,
  "bytes_downloaded": $bytes_downloaded,
  "bits_per_second": $bits_per_sec,
  "mbps": $mbps
}
EOF
        log_debug "測試結果已儲存: $output_file"
    fi

    # 清理暫存檔案
    rm -f "$temp_download"

    echo "$bits_per_sec"

    return 0
}

# ==========================================
# 自動選擇測試工具
# ==========================================

# 選擇可用的測試工具
select_test_tool() {
    local mode="${1:-auto}"

    case "$mode" in
        iperf3)
            if check_iperf3; then
                echo "iperf3"
                return 0
            else
                log_error "iperf3 不可用"
                return 1
            fi
            ;;
        curl)
            if check_curl; then
                echo "curl"
                return 0
            else
                log_error "curl 不可用"
                return 1
            fi
            ;;
        wget)
            if check_wget; then
                echo "wget"
                return 0
            else
                log_error "wget 不可用"
                return 1
            fi
            ;;
        auto)
            # 優先順序: iperf3 > curl > wget
            if check_iperf3; then
                echo "iperf3"
                return 0
            elif check_curl; then
                echo "curl"
                return 0
            elif check_wget; then
                echo "wget"
                return 0
            else
                log_error "沒有可用的測試工具"
                return 1
            fi
            ;;
        *)
            log_error "不支援的測試模式: $mode"
            return 1
            ;;
    esac
}

# ==========================================
# 通用測試函數
# ==========================================

# 執行網路測試（自動選擇工具）
# 參數: $1=target (server或url), $2=duration, $3=mode, $4=output_file
run_network_test() {
    local target="$1"
    local duration="${2:-10}"
    local mode="${3:-auto}"
    local output_file="${4:-}"

    # 選擇測試工具
    local tool
    tool=$(select_test_tool "$mode")
    local select_result=$?

    if [ $select_result -ne 0 ]; then
        log_error "無法選擇測試工具"
        return 1
    fi

    log_info "使用測試工具: $tool"

    # 根據工具執行測試
    case "$tool" in
        iperf3)
            run_iperf3_test "$target" "$duration" "$output_file"
            ;;
        curl)
            run_curl_test "$target" "$duration" "$output_file"
            ;;
        wget)
            run_wget_test "$target" "$duration" "$output_file"
            ;;
        *)
            log_error "未知的測試工具: $tool"
            return 1
            ;;
    esac
}

# ==========================================
# 錯誤處理與重試機制
# ==========================================

# 帶重試的網路測試
# 參數: $1=target, $2=duration, $3=mode, $4=output_file, $5=max_retries
run_network_test_with_retry() {
    local target="$1"
    local duration="${2:-10}"
    local mode="${3:-auto}"
    local output_file="${4:-}"
    local max_retries="${5:-${MAX_RETRIES:-3}}"

    local attempt=1
    local success=false

    while [ $attempt -le $max_retries ]; do
        log_info "測試嘗試 $attempt/$max_retries"

        if run_network_test "$target" "$duration" "$mode" "$output_file"; then
            success=true
            log_info "測試成功"
            break
        else
            log_warn "測試失敗 (嘗試 $attempt/$max_retries)"

            if [ $attempt -lt $max_retries ]; then
                local retry_delay="${RETRY_INTERVAL:-2}"
                log_info "等待 ${retry_delay} 秒後重試..."
                sleep "$retry_delay"
            fi

            ((attempt++))
        fi
    done

    if [ "$success" = false ]; then
        log_error "測試失敗，已達最大重試次數 ($max_retries)"
        return 1
    fi

    return 0
}

# 驗證測試結果
# 參數: $1=result_value, $2=min_threshold
validate_test_result() {
    local result="$1"
    local min_threshold="${2:-0}"

    # 檢查結果是否為數字
    if ! [[ "$result" =~ ^[0-9.]+$ ]]; then
        log_warn "測試結果無效: $result"
        return 1
    fi

    # 檢查結果是否超過最小閾值
    if (( $(echo "$result < $min_threshold" | bc -l) )); then
        log_warn "測試結果低於閾值: $result < $min_threshold"
        return 1
    fi

    return 0
}

# 匯出函數供其他腳本使用
export -f check_iperf3 check_curl check_wget
export -f run_iperf3_test parse_iperf3_output
export -f run_curl_test run_wget_test
export -f select_test_tool run_network_test
export -f run_network_test_with_retry validate_test_result
