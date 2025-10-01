#!/usr/bin/env bash
# bandwidth-test.sh - 機房頻寬測試工具主程式
# 支援併發多執行緒頻寬測試與報表生成

set -euo pipefail

# ==========================================
# 全域變數
# ==========================================

# 腳本目錄
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 預設配置
DEFAULT_CONFIG_DIR="${SCRIPT_DIR}/config"
DEFAULT_SERVERS_CONF="${DEFAULT_CONFIG_DIR}/servers.conf"
DEFAULT_SETTINGS_CONF="${DEFAULT_CONFIG_DIR}/settings.conf"

# 載入函數庫
LIB_DIR="${SCRIPT_DIR}/lib"
source "${LIB_DIR}/utils.sh" || {
    echo "錯誤: 無法載入 utils.sh" >&2
    exit 1
}
source "${LIB_DIR}/network.sh" || {
    echo "錯誤: 無法載入 network.sh" >&2
    exit 1
}
source "${LIB_DIR}/concurrent.sh" || {
    echo "錯誤: 無法載入 concurrent.sh" >&2
    exit 1
}
source "${LIB_DIR}/reporter.sh" || {
    echo "錯誤: 無法載入 reporter.sh" >&2
    exit 1
}

# 版本資訊
readonly VERSION="0.1.0"
readonly PROGRAM_NAME="bandwidth-test"

# 預設值
THREAD_COUNT=10
TEST_DURATION=60
OUTPUT_FORMAT="table"
CONFIG_FILE=""
VERBOSE=false
DRY_RUN=false

# 暫存檔案清單
TEMP_FILES=()

# ==========================================
# 清理函數
# ==========================================

cleanup() {
    log_debug "執行清理作業..."

    # 清理暫存檔案
    if [ ${#TEMP_FILES[@]} -gt 0 ]; then
        for temp_file in "${TEMP_FILES[@]}"; do
            if [ -f "$temp_file" ]; then
                rm -f "$temp_file"
                log_debug "已刪除暫存檔案: $temp_file"
            fi
        done
    fi

    # 終止所有子程序
    local jobs
    jobs=$(jobs -p)
    if [ -n "$jobs" ]; then
        log_debug "終止子程序: $jobs"
        kill $jobs 2>/dev/null || true
    fi

    log_debug "清理完成"
}

# ==========================================
# 顯示使用說明
# ==========================================

show_usage() {
    cat << EOF
使用方法: $PROGRAM_NAME [選項]

機房頻寬測試工具 - 支援併發多執行緒測試與報表生成

選項:
  -t, --threads NUM      併發執行緒數 (預設: 10)
  -d, --duration SEC     測試時長（秒） (預設: 60)
  -o, --output FORMAT    輸出格式: table|json|csv (預設: table)
  -f, --file PATH        輸出檔案路徑
  -c, --config FILE      使用指定的配置檔案
  -s, --server HOST:PORT 指定測試伺服器
  -m, --mode MODE        測試模式: iperf3|curl|wget|auto (預設: auto)
  -i, --interval SEC     報告間隔（秒） (預設: 5)
  -r, --retries NUM      失敗重試次數 (預設: 3)
  -l, --log FILE         日誌檔案路徑
  -v, --verbose          詳細輸出
  -h, --help             顯示此說明
  -V, --version          顯示版本資訊
      --dry-run          Dry run 模式（不實際執行測試）

範例:
  # 使用預設設定測試
  $PROGRAM_NAME

  # 指定 20 個執行緒，測試 120 秒
  $PROGRAM_NAME -t 20 -d 120

  # 輸出 JSON 格式到檔案
  $PROGRAM_NAME -o json -f results/test.json

  # 使用自訂配置檔
  $PROGRAM_NAME -c config/custom.conf

  # 指定測試伺服器
  $PROGRAM_NAME -s iperf.example.com:5201

  # 詳細輸出模式
  $PROGRAM_NAME -v -l logs/test.log

更多資訊請參閱: README.md
EOF
}

# ==========================================
# 顯示版本資訊
# ==========================================

show_version() {
    cat << EOF
$PROGRAM_NAME version $VERSION

機房頻寬測試工具
Copyright (c) 2025

授權: MIT License
專案網址: https://github.com/yourusername/bandwidth-test
EOF
}

# ==========================================
# 參數解析
# ==========================================

parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -t|--threads)
                THREAD_COUNT="$2"
                validate_number "$THREAD_COUNT" "執行緒數" 1 100
                shift 2
                ;;
            -d|--duration)
                TEST_DURATION="$2"
                validate_number "$TEST_DURATION" "測試時長" 10 86400
                shift 2
                ;;
            -o|--output)
                OUTPUT_FORMAT="$2"
                if [[ ! "$OUTPUT_FORMAT" =~ ^(table|json|csv)$ ]]; then
                    die "不支援的輸出格式: $OUTPUT_FORMAT"
                fi
                shift 2
                ;;
            -f|--file)
                OUTPUT_FILE="$2"
                shift 2
                ;;
            -c|--config)
                CONFIG_FILE="$2"
                validate_file_exists "$CONFIG_FILE" "配置檔案"
                shift 2
                ;;
            -s|--server)
                CUSTOM_SERVER="$2"
                shift 2
                ;;
            -m|--mode)
                TEST_MODE="$2"
                if [[ ! "$TEST_MODE" =~ ^(iperf3|curl|wget|auto)$ ]]; then
                    die "不支援的測試模式: $TEST_MODE"
                fi
                shift 2
                ;;
            -i|--interval)
                REPORT_INTERVAL="$2"
                validate_number "$REPORT_INTERVAL" "報告間隔" 1 3600
                shift 2
                ;;
            -r|--retries)
                MAX_RETRIES="$2"
                validate_number "$MAX_RETRIES" "重試次數" 0 10
                shift 2
                ;;
            -l|--log)
                LOG_FILE="$2"
                shift 2
                ;;
            -v|--verbose)
                VERBOSE=true
                LOG_LEVEL=$LOG_LEVEL_DEBUG
                shift
                ;;
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            -h|--help)
                show_usage
                exit 0
                ;;
            -V|--version)
                show_version
                exit 0
                ;;
            *)
                log_error "未知的選項: $1"
                show_usage
                exit 1
                ;;
        esac
    done
}

# ==========================================
# 載入配置
# ==========================================

load_configuration() {
    log_info "載入配置..."

    # 載入預設設定
    if [ -f "$DEFAULT_SETTINGS_CONF" ]; then
        log_debug "載入預設設定: $DEFAULT_SETTINGS_CONF"
        source "$DEFAULT_SETTINGS_CONF"
    else
        log_warn "預設設定檔不存在: $DEFAULT_SETTINGS_CONF"
    fi

    # 載入伺服器配置
    if [ -f "$DEFAULT_SERVERS_CONF" ]; then
        log_debug "載入伺服器配置: $DEFAULT_SERVERS_CONF"
        source "$DEFAULT_SERVERS_CONF"
    else
        log_warn "伺服器配置檔不存在: $DEFAULT_SERVERS_CONF"
    fi

    # 載入自訂配置（覆蓋預設值）
    if [ -n "$CONFIG_FILE" ]; then
        log_debug "載入自訂配置: $CONFIG_FILE"
        source "$CONFIG_FILE"
    fi

    log_info "配置載入完成"
}

# ==========================================
# 環境檢查
# ==========================================

check_environment() {
    log_info "檢查執行環境..."

    # 檢查依賴工具
    if ! check_dependencies; then
        die "環境檢查失敗: 缺少必要的依賴工具"
    fi

    # 檢查並建立必要目錄
    ensure_directory "${RESULT_DIR:-./results}"
    ensure_directory "${LOG_DIR:-./logs}"

    # 驗證目錄可寫
    validate_directory_writable "${RESULT_DIR:-./results}" "結果目錄"
    validate_directory_writable "${LOG_DIR:-./logs}" "日誌目錄"

    log_info "環境檢查通過"
}

# ==========================================
# 顯示測試配置
# ==========================================

show_configuration() {
    log_info "========================================="
    log_info "頻寬測試配置"
    log_info "========================================="
    log_info "執行緒數: $THREAD_COUNT"
    log_info "測試時長: ${TEST_DURATION} 秒"
    log_info "輸出格式: $OUTPUT_FORMAT"
    log_info "測試模式: ${TEST_MODE:-auto}"
    log_info "========================================="
}

# ==========================================
# 主測試函數
# ==========================================

run_bandwidth_test() {
    log_info "開始頻寬測試..."

    if [ "$DRY_RUN" = true ]; then
        log_info "[DRY RUN] 模擬測試執行"
        log_info "[DRY RUN] 將啟動 $THREAD_COUNT 個執行緒"
        log_info "[DRY RUN] 測試時長: ${TEST_DURATION} 秒"
        return 0
    fi

    # 建立測試日誌目錄
    local test_log_dir="${LOG_DIR:-./logs}/test-$(date +%Y%m%d-%H%M%S)"
    ensure_directory "$test_log_dir"

    # 選擇測試目標
    local test_target
    if [ -n "${CUSTOM_SERVER:-}" ]; then
        test_target="$CUSTOM_SERVER"
        log_info "使用自訂伺服器: $test_target"
    elif [ -n "${IPERF_SERVERS:-}" ] && [ "${#IPERF_SERVERS[@]}" -gt 0 ]; then
        test_target="${IPERF_SERVERS[0]}"
        log_info "使用預設伺服器: $test_target"
    elif [ -n "${DOWNLOAD_URLS:-}" ] && [ "${#DOWNLOAD_URLS[@]}" -gt 0 ]; then
        test_target="${DOWNLOAD_URLS[0]}"
        log_info "使用下載測試: $test_target"
    else
        log_error "沒有可用的測試目標"
        return 1
    fi

    # 執行併發測試
    run_concurrent_tests "$THREAD_COUNT" "$test_target" "$TEST_DURATION" "${TEST_MODE:-auto}" "$test_log_dir"

    # 收集測試結果
    local result_file="${RESULT_DIR:-./results}/bandwidth-test-$(date +%Y%m%d-%H%M%S).json"
    ensure_directory "$(dirname "$result_file")"

    collect_thread_results "$test_log_dir" "$result_file"

    # 生成報表
    log_info "生成測試報表..."

    case "${OUTPUT_FORMAT:-table}" in
        table)
            generate_table_report "$result_file"
            generate_text_chart "$result_file" 2>/dev/null || true
            ;;
        json)
            local json_output="${OUTPUT_FILE:-${result_file%.json}-formatted.json}"
            generate_json_report "$result_file" "$json_output"
            cat "$json_output"
            ;;
        csv)
            local csv_output="${OUTPUT_FILE:-${result_file%.json}.csv}"
            generate_csv_report "$result_file" "$csv_output"
            log_info "CSV 報表: $csv_output"
            ;;
    esac

    # 生成摘要報告
    if [ "${GENERATE_SUMMARY:-true}" = true ]; then
        local summary_file="${result_file%.json}-summary.txt"
        generate_summary_report "$result_file" "$summary_file"
    fi

    # 清理暫存檔案（如果設定不保留）
    if [ "${KEEP_TEMP_FILES:-false}" = false ]; then
        cleanup_thread_files "$test_log_dir"
    fi

    log_info "測試結果已儲存: $result_file"

    return 0
}

# ==========================================
# 主程式
# ==========================================

main() {
    # 設定信號處理
    setup_trap cleanup

    # 顯示標題
    log_info "========================================="
    log_info "機房頻寬測試工具 v$VERSION"
    log_info "========================================="

    # 先載入配置（取得預設值）
    load_configuration

    # 解析命令列參數（覆蓋配置檔案）
    parse_arguments "$@"

    # 環境檢查
    check_environment

    # 顯示配置資訊
    show_configuration

    # 執行測試
    run_bandwidth_test

    # 顯示完成訊息
    log_info "========================================="
    log_info "測試完成"
    log_info "========================================="

    return 0
}

# 執行主程式
main "$@"
