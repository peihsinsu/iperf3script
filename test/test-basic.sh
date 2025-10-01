#!/usr/bin/env bash
# test-basic.sh - 基本功能測試

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=== 基本功能測試 ==="
echo ""

# 測試 1: 幫助訊息
echo "測試 1: 顯示幫助訊息"
if "$PROJECT_DIR/bandwidth-test.sh" --help > /dev/null 2>&1; then
    echo "✓ 通過"
else
    echo "✗ 失敗"
    exit 1
fi

# 測試 2: 版本資訊
echo "測試 2: 顯示版本資訊"
if "$PROJECT_DIR/bandwidth-test.sh" --version > /dev/null 2>&1; then
    echo "✓ 通過"
else
    echo "✗ 失敗"
    exit 1
fi

# 測試 3: Dry run 模式
echo "測試 3: Dry run 模式"
if "$PROJECT_DIR/bandwidth-test.sh" --dry-run -t 3 -d 5 > /dev/null 2>&1; then
    echo "✓ 通過"
else
    echo "✗ 失敗"
    exit 1
fi

# 測試 4: 參數驗證
echo "測試 4: 參數驗證（無效執行緒數）"
if ! "$PROJECT_DIR/bandwidth-test.sh" -t 999 --dry-run > /dev/null 2>&1; then
    echo "✓ 通過（正確拒絕無效參數）"
else
    echo "✗ 失敗"
    exit 1
fi

# 測試 5: 配置檔案載入
echo "測試 5: 配置檔案載入"
if [ -f "$PROJECT_DIR/config/settings.conf" ] && [ -f "$PROJECT_DIR/config/servers.conf" ]; then
    echo "✓ 通過"
else
    echo "✗ 失敗"
    exit 1
fi

echo ""
echo "=== 所有基本測試通過 ==="
