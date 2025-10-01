#!/usr/bin/env bash
# monitor.sh - 即時監控模組
# 提供即時進度顯示、狀態監控等功能

set -euo pipefail

# 載入依賴
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/utils.sh" 2>/dev/null || {
    echo "錯誤: 無法載入 utils.sh" >&2
    exit 1
}

# 全域變數
MONITOR_PID=""
MONITOR_RUNNING=false

# ==========================================
# 即時監控函數
# ==========================================

# 啟動即時監控
# 參數: $1=log_dir, $2=thread_count, $3=update_interval
start_realtime_monitor() {
    local log_dir="$1"
    local thread_count="$2"
    local update_interval="${3:-2}"

    log_debug "啟動即時監控 (更新間隔: ${update_interval}秒)"

    # 在背景執行監控
    (
        realtime_monitor_worker "$log_dir" "$thread_count" "$update_interval"
    ) &

    MONITOR_PID=$!
    MONITOR_RUNNING=true

    log_debug "監控程序已啟動 (PID: $MONITOR_PID)"
}

# 停止即時監控
stop_realtime_monitor() {
    if [ "$MONITOR_RUNNING" = true ] && [ -n "$MONITOR_PID" ]; then
        log_debug "停止監控程序 (PID: $MONITOR_PID)"
        kill "$MONITOR_PID" 2>/dev/null || true
        wait "$MONITOR_PID" 2>/dev/null || true
        MONITOR_RUNNING=false
    fi
}

# 監控工作程序
# 參數: $1=log_dir, $2=thread_count, $3=update_interval
realtime_monitor_worker() {
    local log_dir="$1"
    local thread_count="$2"
    local update_interval="$3"

    # 隱藏游標
    tput civis 2>/dev/null || true

    while true; do
        # 清除螢幕（保持在同一位置更新）
        tput cup 0 0 2>/dev/null || true

        # 顯示監控資訊
        display_realtime_status "$log_dir" "$thread_count"

        sleep "$update_interval"
    done

    # 恢復游標
    tput cnorm 2>/dev/null || true
}

# 顯示即時狀態
# 參數: $1=log_dir, $2=thread_count
display_realtime_status() {
    local log_dir="$1"
    local thread_count="$2"

    # 統計完成的執行緒
    local completed=0
    local running=0
    local failed=0

    if [ -d "$log_dir" ]; then
        completed=$(find "$log_dir" -name "thread-*-summary.txt" 2>/dev/null | wc -l | tr -d ' ')
    fi

    running=$((thread_count - completed))

    # 計算進度百分比
    local progress_percent=0
    if [ "$thread_count" -gt 0 ]; then
        progress_percent=$((completed * 100 / thread_count))
    fi

    # 顯示標題
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║           即時頻寬測試監控                                 ║"
    echo "╠════════════════════════════════════════════════════════════╣"

    # 顯示進度
    printf "║ 進度: %-52s ║\n" "${completed}/${thread_count} (${progress_percent}%)"

    # 進度條
    local bar_width=50
    local filled=$((progress_percent * bar_width / 100))
    local empty=$((bar_width - filled))

    printf "║ ["
    printf "%${filled}s" | tr ' ' '█'
    printf "%${empty}s" | tr ' ' '░'
    printf "] ║\n"

    echo "╠════════════════════════════════════════════════════════════╣"

    # 顯示狀態
    printf "║ 執行中: %-50s ║\n" "$running"
    printf "║ 已完成: %-50s ║\n" "$completed"
    printf "║ 失敗:   %-50s ║\n" "$failed"

    echo "╠════════════════════════════════════════════════════════════╣"

    # 顯示即時統計（如果有資料）
    if [ "$completed" -gt 0 ]; then
        local current_total=0
        local current_avg=0

        # 讀取已完成執行緒的速率
        local summary_files
        summary_files=$(find "$log_dir" -name "thread-*-summary.txt" 2>/dev/null | head -5)

        if [ -n "$summary_files" ]; then
            while IFS= read -r summary_file; do
                if [ -f "$summary_file" ]; then
                    local mbps
                    mbps=$(grep "^mbps=" "$summary_file" 2>/dev/null | cut -d= -f2 || echo "0")
                    current_total=$(echo "$current_total + $mbps" | bc 2>/dev/null || echo "0")
                fi
            done <<< "$summary_files"

            if [ "$completed" -gt 0 ]; then
                current_avg=$(echo "scale=2; $current_total / $completed" | bc 2>/dev/null || echo "0")
            fi
        fi

        printf "║ 當前總頻寬: %-46s ║\n" "${current_total} Mbps"
        printf "║ 平均頻寬:   %-46s ║\n" "${current_avg} Mbps/thread"
    fi

    echo "╚════════════════════════════════════════════════════════════╝"

    # 顯示最近的執行緒狀態
    echo ""
    echo "最近完成的執行緒:"

    local recent_threads
    recent_threads=$(find "$log_dir" -name "thread-*-summary.txt" 2>/dev/null | sort -r | head -3)

    if [ -n "$recent_threads" ]; then
        printf "%-10s %-15s %-15s\n" "Thread" "Speed" "Status"
        printf "%-10s %-15s %-15s\n" "------" "-----" "------"

        while IFS= read -r summary_file; do
            if [ -f "$summary_file" ]; then
                local thread_id mbps
                thread_id=$(grep "^thread_id=" "$summary_file" 2>/dev/null | cut -d= -f2 || echo "?")
                mbps=$(grep "^mbps=" "$summary_file" 2>/dev/null | cut -d= -f2 || echo "0")

                printf "%-10s %-15s %-15s\n" "#$thread_id" "${mbps} Mbps" "✓ 完成"
            fi
        done <<< "$recent_threads"
    else
        echo "  (尚無完成的執行緒)"
    fi

    echo ""
    echo "按 Ctrl+C 終止測試"
    echo ""
}

# ==========================================
# 簡易進度顯示
# ==========================================

# 顯示簡易進度條
# 參數: $1=log_dir, $2=thread_count, $3=update_interval
show_simple_progress() {
    local log_dir="$1"
    local thread_count="$2"
    local update_interval="${3:-5}"

    log_info "開始監控測試進度..."

    while true; do
        # 統計完成數
        local completed=0
        if [ -d "$log_dir" ]; then
            completed=$(find "$log_dir" -name "thread-*-summary.txt" 2>/dev/null | wc -l | tr -d ' ')
        fi

        # 顯示進度
        show_progress "$completed" "$thread_count"

        # 檢查是否全部完成
        if [ "$completed" -ge "$thread_count" ]; then
            echo ""
            log_info "所有執行緒已完成"
            break
        fi

        sleep "$update_interval"
    done
}

# ==========================================
# 統計儀表板
# ==========================================

# 顯示統計儀表板
# 參數: $1=result_file
display_statistics_dashboard() {
    local result_file="$1"

    if [ ! -f "$result_file" ]; then
        log_warn "結果檔案不存在: $result_file"
        return 1
    fi

    # 提取統計資料
    local total_threads total_mbps avg_mbps max_mbps min_mbps

    if check_command "jq"; then
        total_threads=$(jq -r '.total_threads' "$result_file" 2>/dev/null || echo "0")
        total_mbps=$(jq -r '.total_mbps' "$result_file" 2>/dev/null || echo "0")
        avg_mbps=$(jq -r '.average_mbps' "$result_file" 2>/dev/null || echo "0")
        max_mbps=$(jq -r '.max_mbps' "$result_file" 2>/dev/null || echo "0")
        min_mbps=$(jq -r '.min_mbps' "$result_file" 2>/dev/null || echo "0")
    else
        total_threads=$(grep -o '"total_threads"[[:space:]]*:[[:space:]]*[0-9]*' "$result_file" | grep -o '[0-9]*$' || echo "0")
        total_mbps=$(grep -o '"total_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$' || echo "0")
        avg_mbps=$(grep -o '"average_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$' || echo "0")
        max_mbps=$(grep -o '"max_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$' || echo "0")
        min_mbps=$(grep -o '"min_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$' || echo "0")
    fi

    # 顯示儀表板
    echo ""
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║               測試結果統計儀表板                           ║"
    echo "╠════════════════════════════════════════════════════════════╣"
    printf "║ 執行緒數:   %-48s ║\n" "$total_threads"
    echo "╠════════════════════════════════════════════════════════════╣"
    printf "║ 總頻寬:     %-48s ║\n" "${total_mbps} Mbps"
    printf "║ 平均頻寬:   %-48s ║\n" "${avg_mbps} Mbps/thread"
    printf "║ 最大頻寬:   %-48s ║\n" "${max_mbps} Mbps"
    printf "║ 最小頻寬:   %-48s ║\n" "${min_mbps} Mbps"
    echo "╠════════════════════════════════════════════════════════════╣"

    # 計算變異係數
    if [ "$(echo "$avg_mbps > 0" | bc 2>/dev/null || echo 0)" -eq 1 ]; then
        local variance
        variance=$(echo "scale=2; ($max_mbps - $min_mbps) / $avg_mbps * 100" | bc 2>/dev/null || echo "0")
        printf "║ 變異度:     %-48s ║\n" "${variance}%"

        # 品質評估
        if [ "$(echo "$variance < 20" | bc -l 2>/dev/null || echo 0)" -eq 1 ]; then
            printf "║ 評估:       %-48s ║\n" "✓ 優秀（變異 < 20%）"
        elif [ "$(echo "$variance < 50" | bc -l 2>/dev/null || echo 0)" -eq 1 ]; then
            printf "║ 評估:       %-48s ║\n" "⚠ 普通（20% < 變異 < 50%）"
        else
            printf "║ 評估:       %-48s ║\n" "✗ 不穩定（變異 > 50%）"
        fi
    fi

    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""
}

# ==========================================
# 系統資源監控
# ==========================================

# 監控系統資源使用
show_system_resources() {
    echo "系統資源使用情況:"
    echo ""

    # CPU 使用率（如果有 top 或 ps）
    if command -v top >/dev/null 2>&1; then
        local cpu_usage
        cpu_usage=$(top -l 1 -n 0 2>/dev/null | grep "CPU usage" | awk '{print $3}' || echo "N/A")
        echo "  CPU 使用: $cpu_usage"
    fi

    # 記憶體使用（如果有 free 或 vm_stat）
    if command -v free >/dev/null 2>&1; then
        local mem_usage
        mem_usage=$(free -m 2>/dev/null | grep Mem | awk '{printf "%.1f%%", $3/$2 * 100}' || echo "N/A")
        echo "  記憶體使用: $mem_usage"
    elif command -v vm_stat >/dev/null 2>&1; then
        echo "  記憶體: (使用 vm_stat 查看)"
    fi

    # 磁碟使用
    if command -v df >/dev/null 2>&1; then
        local disk_usage
        disk_usage=$(df -h . 2>/dev/null | tail -1 | awk '{print $5}' || echo "N/A")
        echo "  磁碟使用: $disk_usage"
    fi

    echo ""
}

# 匯出函數
export -f start_realtime_monitor stop_realtime_monitor
export -f realtime_monitor_worker display_realtime_status
export -f show_simple_progress
export -f display_statistics_dashboard
export -f show_system_resources
