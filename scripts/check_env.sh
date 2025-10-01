#!/usr/bin/env bash
set -euo pipefail

echo "=== iperf3script 環境檢查 ==="
echo

# 基礎工具檢查
echo "基礎工具:"
tools=("bash" "bc" "awk" "sed")
for tool in "${tools[@]}"; do
    if command -v "$tool" >/dev/null 2>&1; then
        version_info=""
        case "$tool" in
            bash)
                version_info="$($tool --version | head -1)"
                ;;
            bc)
                version_info="$($tool --version | head -1)"
                ;;
            awk)
                version_info="$(awk --version 2>/dev/null | head -1 || echo 'version info unavailable')"
                ;;
            sed)
                version_info="$(sed --version 2>/dev/null | head -1 || echo 'BSD sed')"
                ;;
        esac
        echo "✅ $tool: $version_info"
    else
        echo "❌ $tool: 未安裝"
    fi
done

echo

# 網路測試工具檢查
echo "網路測試工具:"

# iperf3 檢查
if command -v iperf3 >/dev/null 2>&1; then
    echo "✅ iperf3: $(iperf3 --version | head -1)"
else
    echo "⚠️  iperf3: 未安裝 (推薦安裝)"
    echo "   安裝方式:"
    echo "   - Ubuntu/Debian: sudo apt-get install iperf3"
    echo "   - CentOS/RHEL: sudo yum install iperf3"
    echo "   - macOS: brew install iperf3"
fi

# curl 檢查
if command -v curl >/dev/null 2>&1; then
    echo "✅ curl: $(curl --version | head -1)"
else
    echo "⚠️  curl: 未安裝"
fi

# wget 檢查
if command -v wget >/dev/null 2>&1; then
    echo "✅ wget: $(wget --version | head -1)"
else
    echo "⚠️  wget: 未安裝"
fi

echo

# 可選工具檢查
echo "可選工具:"

# GNU Parallel 檢查
if command -v parallel >/dev/null 2>&1; then
    echo "✅ GNU Parallel: $(parallel --version | head -1)"
else
    echo "⚠️  GNU Parallel: 未安裝 (可選，用於進階併發控制)"
    echo "   安裝方式:"
    echo "   - Ubuntu/Debian: sudo apt-get install parallel"
    echo "   - CentOS/RHEL: sudo yum install parallel"
    echo "   - macOS: brew install parallel"
fi

# jq 檢查
if command -v jq >/dev/null 2>&1; then
    echo "✅ jq: $(jq --version)"
else
    echo "⚠️  jq: 未安裝 (可選，用於 JSON 處理)"
fi

echo

# Bash 版本檢查
echo "Bash 版本檢查:"
bash_version="${BASH_VERSION%%.*}"
if [ "$bash_version" -ge 4 ]; then
    echo "✅ Bash 版本: $BASH_VERSION (>= 4.0)"
else
    echo "❌ Bash 版本: $BASH_VERSION (< 4.0，可能不支援某些功能)"
fi

echo

# 專案檔案檢查
echo "專案檔案檢查:"
if [ -f "prd/bandwidth-testing-tool-bash.md" ]; then
    echo "✅ PRD 檔案: prd/bandwidth-testing-tool-bash.md"
else
    echo "❌ PRD 檔案: 未找到"
fi

if [ -f "CLAUDE.md" ]; then
    echo "✅ CLAUDE.md: 已生成"
else
    echo "❌ CLAUDE.md: 未生成"
fi

if [ -f "Makefile" ]; then
    echo "✅ Makefile: 已配置"
else
    echo "⚠️  Makefile: 未配置"
fi

if [ -f "bandwidth-test.sh" ]; then
    echo "✅ 主程式: bandwidth-test.sh"
else
    echo "⚠️  主程式: bandwidth-test.sh 未建立"
fi

echo

# 目錄結構檢查
echo "目錄結構檢查:"
required_dirs=("config" "lib" "logs" "results" "test" "docs" "scripts")
for dir in "${required_dirs[@]}"; do
    if [ -d "$dir" ]; then
        echo "✅ $dir/"
    else
        echo "❌ $dir/ (未建立)"
    fi
done

echo

# 權限檢查
echo "權限檢查:"
if [ -w "." ]; then
    echo "✅ 當前目錄可寫入"
else
    echo "❌ 當前目錄無寫入權限"
fi

if [ -d "logs" ] && [ -w "logs" ]; then
    echo "✅ logs/ 目錄可寫入"
elif [ -d "logs" ]; then
    echo "❌ logs/ 目錄無寫入權限"
fi

if [ -d "results" ] && [ -w "results" ]; then
    echo "✅ results/ 目錄可寫入"
elif [ -d "results" ]; then
    echo "❌ results/ 目錄無寫入權限"
fi

echo

# 摘要
echo "=== 環境檢查摘要 ==="

missing_critical=0
missing_optional=0

# 檢查關鍵工具
for tool in bash bc awk; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        ((missing_critical++))
    fi
done

# 檢查測試工具
if ! command -v iperf3 >/dev/null 2>&1 && ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
    ((missing_critical++))
fi

# 檢查可選工具
if ! command -v parallel >/dev/null 2>&1; then
    ((missing_optional++))
fi

if [ $missing_critical -eq 0 ]; then
    echo "✅ 所有關鍵工具已安裝"
else
    echo "❌ 缺少 $missing_critical 個關鍵工具"
fi

if [ $missing_optional -eq 0 ]; then
    echo "✅ 所有可選工具已安裝"
else
    echo "⚠️  缺少 $missing_optional 個可選工具（不影響基本功能）"
fi

echo
echo "=== 環境檢查完成 ==="

# 返回狀態碼
if [ $missing_critical -gt 0 ]; then
    exit 1
else
    exit 0
fi
