#!/usr/bin/env bash
# concurrent.sh - 併發執行緒管理與數據收集模組
# 提供多執行緒測試管理與結果收集功能

set -euo pipefail

# 載入依賴
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/utils.sh" 2>/dev/null || {
    echo "錯誤: 無法載入 utils.sh" >&2
    exit 1
}
source "${SCRIPT_DIR}/network.sh" 2>/dev/null || {
    echo "錯誤: 無法載入 network.sh" >&2
    exit 1
}

# 全域變數
THREAD_PIDS=()
THREAD_RESULTS=()

# ==========================================
# 執行緒管理函數
# ==========================================

# 單一執行緒測試任務
# 參數: $1=thread_id, $2=target, $3=duration, $4=mode, $5=log_dir
thread_worker() {
    local thread_id="$1"
    local target="$2"
    local duration="$3"
    local mode="$4"
    local log_dir="$5"

    # 建立執行緒專用日誌檔
    local thread_log="${log_dir}/thread-${thread_id}.log"
    local thread_result="${log_dir}/thread-${thread_id}.json"

    # 記錄開始時間
    local start_time
    start_time=$(date +%s)

    log_info "執行緒 #${thread_id} 開始測試..." > "$thread_log"

    # 執行測試
    local bits_per_sec=0
    if bits_per_sec=$(run_network_test "$target" "$duration" "$mode" "$thread_result" 2>> "$thread_log"); then
        log_info "執行緒 #${thread_id} 測試完成" >> "$thread_log"
    else
        log_error "執行緒 #${thread_id} 測試失敗" >> "$thread_log"
        bits_per_sec=0
    fi

    # 記錄結束時間
    local end_time
    end_time=$(date +%s)
    local elapsed=$((end_time - start_time))

    # 儲存結果摘要
    local mbps
    mbps=$(echo "scale=2; $bits_per_sec / 1000000" | bc 2>/dev/null || echo "0")

    cat > "${log_dir}/thread-${thread_id}-summary.txt" << EOF
thread_id=$thread_id
start_time=$start_time
end_time=$end_time
elapsed=$elapsed
bits_per_second=$bits_per_sec
mbps=$mbps
target=$target
mode=$mode
EOF

    log_info "執行緒 #${thread_id}: ${mbps} Mbps (${elapsed}秒)" >> "$thread_log"
}

# ==========================================
# 併發測試管理
# ==========================================

# 執行併發測試
# 參數: $1=thread_count, $2=target, $3=duration, $4=mode, $5=log_dir
run_concurrent_tests() {
    local thread_count="$1"
    local target="$2"
    local duration="$3"
    local mode="$4"
    local log_dir="$5"

    log_info "========================================="
    log_info "啟動併發測試"
    log_info "執行緒數: $thread_count"
    log_info "測試目標: $target"
    log_info "測試時長: ${duration} 秒"
    log_info "測試模式: $mode"
    log_info "========================================="

    # 確保日誌目錄存在
    ensure_directory "$log_dir"

    # 清空執行緒記錄
    THREAD_PIDS=()

    # 啟動所有執行緒
    log_info "啟動 $thread_count 個測試執行緒..."

    for ((i=1; i<=thread_count; i++)); do
        # 啟動背景執行緒
        thread_worker "$i" "$target" "$duration" "$mode" "$log_dir" &
        local pid=$!
        THREAD_PIDS+=("$pid")

        log_debug "執行緒 #$i 已啟動 (PID: $pid)"

        # 避免同時啟動過多執行緒
        if [ "${PROCESS_START_DELAY:-0}" -gt 0 ]; then
            sleep "0.${PROCESS_START_DELAY}"
        fi
    done

    log_info "所有執行緒已啟動，等待完成..."

    # 等待所有執行緒完成
    local completed=0
    local failed=0

    for pid in "${THREAD_PIDS[@]}"; do
        if wait "$pid"; then
            ((completed++))
            log_debug "執行緒 PID $pid 完成"
        else
            ((failed++))
            log_warn "執行緒 PID $pid 失敗"
        fi
    done

    log_info "========================================="
    log_info "併發測試完成"
    log_info "完成: $completed, 失敗: $failed"
    log_info "========================================="

    return 0
}

# ==========================================
# 數據收集與彙總
# ==========================================

# 收集所有執行緒的結果
# 參數: $1=log_dir, $2=output_file (可選)
collect_thread_results() {
    local log_dir="$1"
    local output_file="${2:-}"

    log_info "收集測試結果..."

    # 尋找所有摘要檔案
    local summary_files
    summary_files=$(find "$log_dir" -name "thread-*-summary.txt" 2>/dev/null | sort)

    if [ -z "$summary_files" ]; then
        log_error "找不到測試結果"
        return 1
    fi

    # 統計資料
    local total_threads=0
    local total_mbps=0
    local speeds=()

    # 讀取每個執行緒的結果
    while IFS= read -r summary_file; do
        if [ ! -f "$summary_file" ]; then
            continue
        fi

        # 載入執行緒結果
        source "$summary_file"

        ((total_threads++))

        # 累加速率
        total_mbps=$(echo "$total_mbps + $mbps" | bc)
        speeds+=("$mbps")

        log_debug "執行緒 #${thread_id}: ${mbps} Mbps"
    done <<< "$summary_files"

    # 計算統計資料
    local avg_mbps
    avg_mbps=$(echo "scale=2; $total_mbps / $total_threads" | bc 2>/dev/null || echo "0")

    local max_mbps
    max_mbps=$(calculate_max "${speeds[@]}")

    local min_mbps
    min_mbps=$(calculate_min "${speeds[@]}")

    # 輸出統計結果
    log_info "========================================="
    log_info "測試結果統計"
    log_info "========================================="
    log_info "執行緒數: $total_threads"
    log_info "總頻寬: ${total_mbps} Mbps"
    log_info "平均頻寬: ${avg_mbps} Mbps/thread"
    log_info "最大頻寬: ${max_mbps} Mbps"
    log_info "最小頻寬: ${min_mbps} Mbps"
    log_info "========================================="

    # 如果指定輸出檔案，儲存統計資料
    if [ -n "$output_file" ]; then
        cat > "$output_file" << EOF
{
  "total_threads": $total_threads,
  "total_mbps": $total_mbps,
  "average_mbps": $avg_mbps,
  "max_mbps": $max_mbps,
  "min_mbps": $min_mbps,
  "threads": [
EOF

        # 寫入每個執行緒的詳細資料
        local first=true
        while IFS= read -r summary_file; do
            if [ ! -f "$summary_file" ]; then
                continue
            fi

            source "$summary_file"

            if [ "$first" = true ]; then
                first=false
            else
                echo "," >> "$output_file"
            fi

            cat >> "$output_file" << THREAD_EOF
    {
      "thread_id": $thread_id,
      "mbps": $mbps,
      "bits_per_second": $bits_per_sec,
      "elapsed": $elapsed,
      "target": "$target"
    }
THREAD_EOF
        done <<< "$summary_files"

        cat >> "$output_file" << EOF

  ]
}
EOF

        log_info "統計結果已儲存: $output_file"
    fi

    return 0
}

# ==========================================
# 進度監控
# ==========================================

# 監控執行緒進度
# 參數: $1=log_dir, $2=thread_count, $3=update_interval
monitor_progress() {
    local log_dir="$1"
    local thread_count="$2"
    local update_interval="${3:-5}"

    log_info "開始監控測試進度 (每 ${update_interval} 秒更新)..."

    while true; do
        # 檢查有多少執行緒完成
        local completed
        completed=$(find "$log_dir" -name "thread-*-summary.txt" 2>/dev/null | wc -l | tr -d ' ')

        # 顯示進度
        if [ "${SHOW_PROGRESS:-true}" = true ]; then
            show_progress "$completed" "$thread_count"
        fi

        # 如果所有執行緒都完成，退出
        if [ "$completed" -ge "$thread_count" ]; then
            echo  # 換行
            log_info "所有執行緒已完成"
            break
        fi

        sleep "$update_interval"
    done
}

# ==========================================
# 清理函數
# ==========================================

# 清理執行緒相關檔案
# 參數: $1=log_dir
cleanup_thread_files() {
    local log_dir="$1"

    log_debug "清理執行緒檔案: $log_dir"

    # 保留結果檔案，只刪除暫存檔
    find "$log_dir" -name "thread-*.log" -delete 2>/dev/null || true
    find "$log_dir" -name "thread-*-summary.txt" -delete 2>/dev/null || true

    log_debug "清理完成"
}

# 終止所有執行緒
stop_all_threads() {
    log_warn "終止所有執行緒..."

    for pid in "${THREAD_PIDS[@]}"; do
        if is_process_running "$pid"; then
            log_debug "終止執行緒 PID: $pid"
            kill "$pid" 2>/dev/null || true
        fi
    done

    # 等待所有程序終止
    wait 2>/dev/null || true

    log_info "所有執行緒已終止"
}

# 匯出函數
export -f thread_worker
export -f run_concurrent_tests
export -f collect_thread_results
export -f monitor_progress
export -f cleanup_thread_files
export -f stop_all_threads
