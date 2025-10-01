#!/usr/bin/env bash
# reporter.sh - 報表生成模組
# 提供 table, JSON, CSV 等格式的報表輸出

set -euo pipefail

# 載入依賴
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/utils.sh" 2>/dev/null || {
    echo "錯誤: 無法載入 utils.sh" >&2
    exit 1
}

# ==========================================
# 表格格式報表
# ==========================================

# 生成表格格式報表
# 參數: $1=result_file (JSON)
generate_table_report() {
    local result_file="$1"

    if [ ! -f "$result_file" ]; then
        log_error "結果檔案不存在: $result_file"
        return 1
    fi

    # 讀取統計資料
    local total_threads total_mbps avg_mbps max_mbps min_mbps

    if check_command "jq"; then
        total_threads=$(jq -r '.total_threads' "$result_file")
        total_mbps=$(jq -r '.total_mbps' "$result_file")
        avg_mbps=$(jq -r '.average_mbps' "$result_file")
        max_mbps=$(jq -r '.max_mbps' "$result_file")
        min_mbps=$(jq -r '.min_mbps' "$result_file")
    else
        # 簡單解析（無 jq）
        total_threads=$(grep -o '"total_threads"[[:space:]]*:[[:space:]]*[0-9]*' "$result_file" | grep -o '[0-9]*$')
        total_mbps=$(grep -o '"total_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$')
        avg_mbps=$(grep -o '"average_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$')
        max_mbps=$(grep -o '"max_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$')
        min_mbps=$(grep -o '"min_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$')
    fi

    # 生成報表
    echo ""
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║              頻寬測試報表                                  ║"
    echo "╠════════════════════════════════════════════════════════════╣"
    printf "║ 測試時間: %-48s ║\n" "$(date '+%Y-%m-%d %H:%M:%S')"
    printf "║ 執行緒數: %-48s ║\n" "$total_threads"
    echo "╠════════════════════════════════════════════════════════════╣"
    echo "║  匯總統計                                                  ║"
    echo "╠════════════════════════════════════════════════════════════╣"
    printf "║ 總頻寬:   %-48s ║\n" "${total_mbps} Mbps"
    printf "║ 平均頻寬: %-48s ║\n" "${avg_mbps} Mbps/thread"
    printf "║ 最大頻寬: %-48s ║\n" "${max_mbps} Mbps"
    printf "║ 最小頻寬: %-48s ║\n" "${min_mbps} Mbps"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""

    # 如果有執行緒詳情，顯示表格
    if check_command "jq" && [ "$(jq '.threads | length' "$result_file")" -gt 0 ]; then
        echo "執行緒詳情:"
        echo ""
        printf "%-10s %-20s %-15s %-15s\n" "Thread" "Mbps" "Elapsed(s)" "Bits/sec"
        printf "%-10s %-20s %-15s %-15s\n" "------" "----" "----------" "---------"

        # 使用 jq 提取執行緒資料
        jq -r '.threads[] | "\(.thread_id)\t\(.mbps)\t\(.elapsed)\t\(.bits_per_second)"' "$result_file" | \
        while IFS=$'\t' read -r thread_id mbps elapsed bits; do
            printf "%-10s %-20s %-15s %-15s\n" "$thread_id" "$mbps" "$elapsed" "$bits"
        done

        echo ""
    fi

    return 0
}

# ==========================================
# JSON 格式報表
# ==========================================

# 生成 JSON 格式報表（帶格式化）
# 參數: $1=result_file (JSON), $2=output_file
generate_json_report() {
    local result_file="$1"
    local output_file="$2"

    if [ ! -f "$result_file" ]; then
        log_error "結果檔案不存在: $result_file"
        return 1
    fi

    # 加入時間戳與版本資訊
    local timestamp
    timestamp=$(date -u '+%Y-%m-%dT%H:%M:%SZ')

    if check_command "jq"; then
        # 使用 jq 格式化並加入額外資訊
        jq --arg timestamp "$timestamp" \
           --arg version "0.1.0" \
           '. + {timestamp: $timestamp, version: $version}' \
           "$result_file" > "$output_file"
    else
        # 簡單複製（無 jq）
        cp "$result_file" "$output_file"
    fi

    log_info "JSON 報表已生成: $output_file"

    return 0
}

# ==========================================
# CSV 格式報表
# ==========================================

# 生成 CSV 格式報表
# 參數: $1=result_file (JSON), $2=output_file
generate_csv_report() {
    local result_file="$1"
    local output_file="$2"

    if [ ! -f "$result_file" ]; then
        log_error "結果檔案不存在: $result_file"
        return 1
    fi

    # CSV 標頭
    echo "thread_id,mbps,bits_per_second,elapsed,target" > "$output_file"

    # 提取執行緒資料
    if check_command "jq"; then
        jq -r '.threads[] | "\(.thread_id),\(.mbps),\(.bits_per_second),\(.elapsed),\(.target)"' \
           "$result_file" >> "$output_file"
    else
        # 簡單解析（無 jq）
        log_warn "建議安裝 jq 以獲得更準確的 CSV 輸出"
        # 這裡需要更複雜的解析邏輯，暫時輸出警告
        echo "# 需要 jq 工具來生成 CSV 報表" >> "$output_file"
    fi

    log_info "CSV 報表已生成: $output_file"

    return 0
}

# ==========================================
# 報表統計摘要
# ==========================================

# 生成統計摘要（文字格式）
# 參數: $1=result_file (JSON), $2=output_file
generate_summary_report() {
    local result_file="$1"
    local output_file="$2"

    if [ ! -f "$result_file" ]; then
        log_error "結果檔案不存在: $result_file"
        return 1
    fi

    # 讀取統計資料
    local total_threads total_mbps avg_mbps max_mbps min_mbps

    if check_command "jq"; then
        total_threads=$(jq -r '.total_threads' "$result_file")
        total_mbps=$(jq -r '.total_mbps' "$result_file")
        avg_mbps=$(jq -r '.average_mbps' "$result_file")
        max_mbps=$(jq -r '.max_mbps' "$result_file")
        min_mbps=$(jq -r '.min_mbps' "$result_file")
    else
        total_threads=$(grep -o '"total_threads"[[:space:]]*:[[:space:]]*[0-9]*' "$result_file" | grep -o '[0-9]*$')
        total_mbps=$(grep -o '"total_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$')
        avg_mbps=$(grep -o '"average_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$')
        max_mbps=$(grep -o '"max_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$')
        min_mbps=$(grep -o '"min_mbps"[[:space:]]*:[[:space:]]*[0-9.]*' "$result_file" | grep -o '[0-9.]*$')
    fi

    # 生成摘要文件
    cat > "$output_file" << EOF
頻寬測試摘要報告
==========================================

測試時間: $(date '+%Y-%m-%d %H:%M:%S')
測試配置:
  - 執行緒數: $total_threads

測試結果:
  - 總頻寬:   ${total_mbps} Mbps
  - 平均頻寬: ${avg_mbps} Mbps/thread
  - 最大頻寬: ${max_mbps} Mbps
  - 最小頻寬: ${min_mbps} Mbps

頻寬分佈:
  - 最大/最小比例: $(echo "scale=2; $max_mbps / $min_mbps" | bc 2>/dev/null || echo "N/A")
  - 標準差: (待實作)

結論:
EOF

    # 加入簡單的分析
    local variance
    variance=$(echo "scale=2; ($max_mbps - $min_mbps) / $avg_mbps * 100" | bc 2>/dev/null || echo "0")

    if (( $(echo "$variance < 20" | bc -l 2>/dev/null || echo 0) )); then
        echo "  ✓ 各執行緒頻寬表現一致（變異 < 20%）" >> "$output_file"
    elif (( $(echo "$variance < 50" | bc -l 2>/dev/null || echo 0) )); then
        echo "  ⚠ 各執行緒頻寬表現中等變異（20% < 變異 < 50%）" >> "$output_file"
    else
        echo "  ✗ 各執行緒頻寬表現變異較大（變異 > 50%）" >> "$output_file"
    fi

    echo "" >> "$output_file"
    echo "==========================================" >> "$output_file"

    log_info "摘要報告已生成: $output_file"

    return 0
}

# ==========================================
# 文字圖表生成
# ==========================================

# 生成簡單的文字圖表
# 參數: $1=result_file (JSON)
generate_text_chart() {
    local result_file="$1"

    if [ ! -f "$result_file" ]; then
        log_error "結果檔案不存在: $result_file"
        return 1
    fi

    if ! check_command "jq"; then
        log_warn "需要 jq 工具來生成圖表"
        return 1
    fi

    echo ""
    echo "執行緒頻寬分佈圖:"
    echo ""

    # 取得最大值用於縮放
    local max_mbps
    max_mbps=$(jq -r '.max_mbps' "$result_file")

    # 繪製每個執行緒的條形圖
    jq -r '.threads[] | "\(.thread_id)\t\(.mbps)"' "$result_file" | \
    while IFS=$'\t' read -r thread_id mbps; do
        # 計算條形長度（縮放到 50 個字元）
        local bar_length
        bar_length=$(echo "scale=0; ($mbps / $max_mbps) * 50" | bc 2>/dev/null || echo "1")

        # 繪製條形
        printf "Thread %-3s [" "$thread_id"
        printf "%${bar_length}s" | tr ' ' '='
        printf "] %.2f Mbps\n" "$mbps"
    done

    echo ""

    return 0
}

# ==========================================
# 通用報表生成函數
# ==========================================

# 根據格式生成報表
# 參數: $1=result_file (JSON), $2=format (table|json|csv|summary), $3=output_file (可選)
generate_report() {
    local result_file="$1"
    local format="$2"
    local output_file="${3:-}"

    if [ ! -f "$result_file" ]; then
        log_error "結果檔案不存在: $result_file"
        return 1
    fi

    case "$format" in
        table)
            generate_table_report "$result_file"
            ;;
        json)
            if [ -z "$output_file" ]; then
                output_file="${result_file%.json}-formatted.json"
            fi
            generate_json_report "$result_file" "$output_file"
            ;;
        csv)
            if [ -z "$output_file" ]; then
                output_file="${result_file%.json}.csv"
            fi
            generate_csv_report "$result_file" "$output_file"
            ;;
        summary)
            if [ -z "$output_file" ]; then
                output_file="${result_file%.json}-summary.txt"
            fi
            generate_summary_report "$result_file" "$output_file"
            ;;
        *)
            log_error "不支援的報表格式: $format"
            return 1
            ;;
    esac

    return 0
}

# 匯出函數
export -f generate_table_report
export -f generate_json_report
export -f generate_csv_report
export -f generate_summary_report
export -f generate_text_chart
export -f generate_report
