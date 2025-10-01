# 機房頻寬測試工具 (Bandwidth Test Tool)

一個功能強大的 Bash 腳本工具，用於測試機房的對外頻寬，支援併發多執行緒測試與多格式報表生成。

## 功能特色

- ✅ **多種測試模式**: 支援 iperf3、curl、wget 三種測試工具
- ✅ **併發測試**: 支援 1-100 個併發執行緒同時測試
- ✅ **靈活配置**: 豐富的配置選項與命令列參數
- ✅ **多格式報表**: 支援 Table、JSON、CSV 三種輸出格式
- ✅ **即時監控**: 顯示測試進度與即時統計
- ✅ **錯誤處理**: 完善的錯誤處理與重試機制
- ✅ **易於使用**: 零配置即可執行基本測試

## 快速開始

### 環境需求

**必要工具**:
- Bash 4.0+
- bc (浮點運算)
- awk (文字處理)
- 至少一個測試工具: iperf3 / curl / wget

**可選工具**:
- jq (JSON 處理，用於更準確的結果解析)
- GNU Parallel (進階併發控制)

### 安裝依賴

```bash
# Ubuntu/Debian
sudo apt-get install iperf3 bc gawk jq

# CentOS/RHEL
sudo yum install iperf3 bc gawk jq

# macOS
brew install iperf3 jq
```

### 檢查環境

```bash
./scripts/check_env.sh
```

或使用 Makefile:

```bash
make check-deps
```

## 使用方法

### 基本使用

```bash
# 使用預設配置測試（10 執行緒，60 秒）
./bandwidth-test.sh

# 指定執行緒數和時長
./bandwidth-test.sh -t 20 -d 120

# 使用 iperf3 模式測試特定伺服器
./bandwidth-test.sh -m iperf3 -s iperf.example.com:5201 -t 10 -d 60
```

### 輸出格式

```bash
# 表格格式（預設）
./bandwidth-test.sh -o table

# JSON 格式
./bandwidth-test.sh -o json -f results/test.json

# CSV 格式
./bandwidth-test.sh -o csv -f results/test.csv
```

### 進階選項

```bash
# 詳細輸出模式
./bandwidth-test.sh -v -l logs/test.log

# 使用自訂配置檔
./bandwidth-test.sh -c config/mytest.conf

# Dry run 模式（不實際執行測試）
./bandwidth-test.sh --dry-run -t 10 -d 30
```

## Makefile 指令

專案提供了 Makefile 來簡化常用操作：

```bash
make help          # 顯示所有可用指令
make check-deps    # 檢查依賴工具
make setup         # 環境設定與初始化
make run           # 執行預設測試
make run-demo      # 執行示範測試
make test          # 執行所有測試
make clean         # 清理日誌與暫存檔案
make install       # 安裝到系統路徑
make validate      # 驗證腳本語法
```

## 配置文件

### servers.conf

配置測試伺服器與下載 URL：

```bash
# iperf3 伺服器
IPERF_SERVERS=(
    "iperf.par2.as49434.net:9200"
    "ping.online.net:5200"
)

# 下載測試 URL
DOWNLOAD_URLS=(
    "http://cachefly.cachefly.net/100mb.test"
    "http://ipv4.download.thinkbroadband.com/10MB.zip"
)
```

### settings.conf

配置測試參數：

```bash
# 測試參數
THREAD_COUNT=10
TEST_DURATION=60
TEST_MODE="auto"

# 輸出設定
OUTPUT_FORMAT="table"
RESULT_DIR="./results"
LOG_LEVEL=1  # 0=DEBUG, 1=INFO, 2=WARN, 3=ERROR
```

## 專案結構

```
iperf3script/
├── bandwidth-test.sh       # 主程式
├── Makefile                # 專案管理工具
├── config/                 # 配置檔案
│   ├── servers.conf        # 測試伺服器配置
│   └── settings.conf       # 測試參數配置
├── lib/                    # 函數庫模組
│   ├── utils.sh            # 工具函數庫
│   ├── network.sh          # 網路測試模組
│   ├── concurrent.sh       # 併發管理模組
│   └── reporter.sh         # 報表生成模組
├── test/                   # 測試腳本
│   └── test-basic.sh       # 基本功能測試
├── logs/                   # 測試日誌
├── results/                # 測試結果
├── docs/                   # 文件目錄
└── README.md               # 本文件
```

## 報表範例

### 表格格式

```
╔════════════════════════════════════════════════════════════╗
║              頻寬測試報表                                  ║
╠════════════════════════════════════════════════════════════╣
║ 測試時間: 2025-10-01 14:30:00                             ║
║ 執行緒數: 10                                               ║
╠════════════════════════════════════════════════════════════╣
║  匯總統計                                                  ║
╠════════════════════════════════════════════════════════════╣
║ 總頻寬:   1253.4 Mbps                                      ║
║ 平均頻寬: 125.34 Mbps/thread                               ║
║ 最大頻寬: 145.2 Mbps                                       ║
║ 最小頻寬: 98.3 Mbps                                        ║
╚════════════════════════════════════════════════════════════╝
```

### JSON 格式

```json
{
  "total_threads": 10,
  "total_mbps": 1253.4,
  "average_mbps": 125.34,
  "max_mbps": 145.2,
  "min_mbps": 98.3,
  "threads": [
    {
      "thread_id": 1,
      "mbps": 125.3,
      "bits_per_second": 125300000,
      "elapsed": 60
    }
  ]
}
```

## 開發狀態

### 已完成功能 (Phase 1-2)

- ✅ 基礎架構建立
- ✅ 配置管理系統
- ✅ iperf3 測試支援
- ✅ curl/wget 下載測試
- ✅ 併發執行緒管理
- ✅ 數據收集與解析
- ✅ 多格式報表生成（Table/JSON/CSV）
- ✅ 命令列參數解析
- ✅ 環境檢查腳本
- ✅ Makefile 工具鏈

### 開發中功能 (Phase 3)

- 🚧 即時監控顯示
- 🚧 錯誤重試機制
- 🚧 進階日誌系統

### 計劃功能 (Phase 4)

- 📝 完整的測試套件
- 📝 使用範例文件
- 📝 最佳實踐指南

## 注意事項

### 網路測試

- 確保測試伺服器可用且穩定
- 注意防火牆與網路策略限制
- 避免在生產時段進行大規模測試
- 測試會產生實際網路流量

### 系統資源

- 高併發測試會消耗較多系統資源
- 建議先小規模測試驗證環境
- 監控 CPU 和記憶體使用情況

### 數據準確性

- 網路波動會影響測試結果
- 建議多次測試取平均值
- 選擇網路穩定時段進行測試

## 疑難排解

### 找不到 iperf3

```bash
# 安裝 iperf3
sudo apt-get install iperf3  # Ubuntu/Debian
sudo yum install iperf3      # CentOS/RHEL
brew install iperf3          # macOS
```

### 權限錯誤

確保腳本有執行權限：

```bash
chmod +x bandwidth-test.sh
chmod +x scripts/*.sh
```

### JSON 解析錯誤

安裝 jq 工具：

```bash
sudo apt-get install jq
```

## 貢獻

歡迎提交 Issue 和 Pull Request！

## 授權

MIT License

## 相關資源

- [PRD 文件](prd/bandwidth-testing-tool-bash.md)
- [專案配置](CLAUDE.md)
- [iperf3 官方文件](https://iperf.fr/iperf-doc.php)
- [Bash 腳本指南](https://tldp.org/LDP/abs/html/)

---

**版本**: 0.1.0
**建立日期**: 2025-10-01
**作者**: cx009
