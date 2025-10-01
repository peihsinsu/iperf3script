# 機房頻寬測試工具 專案配置

## 專案記憶規則
必須主動呼叫 progress-recorder agent 來記錄重要決策、任務變更、完成事項等關鍵資訊到 progress.md

偵測到以下情況時 **立即自動觸發** progress-recorder：
- 出現「決定使用／最終選擇／將採用」等決策語言
- 出現「必須／不能／要求」等約束語言
- 出現「完成了／實現了／修復了」等完成標識
- 出現「需要／應該／計劃」等新任務
- 重要架構或技術選型變更
- 關鍵問題解決方案確定

當 progress.md 的 Notes/Done 條目過多（>30 條）影響閱讀時，應歸檔到 progress.archive.md

## 專案資訊

### 基本資訊
- **專案名稱**: iperf3script
- **專案類型**: 網路效能測試工具
- **技術棧**: Bash Shell Script
- **測試工具**: iperf3 (主要) / curl / wget (備選)
- **PRD 文件**: [prd/bandwidth-testing-tool-bash.md](./prd/bandwidth-testing-tool-bash.md)

### 開發約束
- 使用 Bash 4.0+ 版本
- 遵循 Shell 腳本最佳實踐
- 實施完整的錯誤處理機制（set -euo pipefail）
- 支援主流 Linux 發行版（Ubuntu, CentOS, Debian, macOS）
- 腳本必須具備可讀性與可維護性
- 完善的參數驗證與輸入檢查
- 提供詳細的日誌記錄與錯誤訊息
- 使用 Makefile 統一管理測試與執行操作
- 所有測試腳本與配置放置於 test/ 資料夾

### 專案管理工具
- **Makefile**: 統一管理測試、清理、安裝等操作
- **TODO.md**: 待辦事項管理，分為 TODO 與 Complete 兩個區塊
- **docs/**: 放置設計文件、API 文件、架構說明等
- **test/**: 放置測試腳本、測試資料、範例配置

### 開發完成規範
- 開發完成請執行測試流程，使用所建立的 Makefile 進行測試
- 提供完整的使用範例與配置範例
- 確保錯誤處理機制完善
- 提供清晰的輸出格式與進度顯示
- 建立完整的使用文件（README.md）

### 架構原則
- 採用模組化設計（lib/ 目錄存放函數庫）
- 主程式（bandwidth-test.sh）保持簡潔
- 配置與程式碼分離（config/ 目錄）
- 日誌與結果輸出分離（logs/ 和 results/ 目錄）
- 實施信號處理與資源清理（trap）
- 支援併發控制與程序管理
- 數據收集與報表生成模組化

## 指令集

### 核心指令
- **record**: 使用 progress-recorder 執行增量合併任務
- **archive**: 使用 progress-recorder 執行快照歸檔任務
- **recap**: 閱讀 progress.md，回顧專案當前狀態
- **doc**: 檢查文件，確認功能已完整描述
- **todo**: 掃描 TODO.md 中未完成的事項（標記為 `[ ]` 的項目）並執行開發，完成後將項目移至 Complete 區塊，改為 `[x]` 標記，並附上完成時間

### 開發指令
- **test**: `make test` - 執行完整測試流程
- **test-basic**: `make test-basic` - 基本功能測試
- **test-concurrent**: `make test-concurrent` - 併發測試
- **test-report**: `make test-report` - 報表生成測試
- **clean**: `make clean` - 清理日誌與暫存檔案
- **install**: `make install` - 安裝到系統路徑
- **check-deps**: `./scripts/check_env.sh` - 檢查依賴工具

## 目錄結構

### 專案結構
```
iperf3script/
├── bandwidth-test.sh       # 主程式入口
├── config/                 # 配置檔案
│   ├── servers.conf        # 測試伺服器配置
│   └── settings.conf       # 測試參數配置
├── lib/                    # 函數庫模組
│   ├── network.sh          # 網路測試核心函數
│   ├── reporter.sh         # 報表生成模組
│   ├── monitor.sh          # 即時監控模組
│   └── utils.sh            # 工具函數庫
├── logs/                   # 測試日誌目錄
├── results/                # 測試結果輸出
├── test/                   # 測試腳本與範例
│   ├── test-basic.sh       # 基本功能測試
│   ├── test-concurrent.sh  # 併發測試
│   └── example-configs/    # 範例配置
├── docs/                   # 文件目錄
│   ├── decisions/          # 架構決策記錄 (ADR)
│   ├── api/                # API/介面文件
│   ├── design/             # 技術設計文件
│   └── development/        # 開發指南
├── scripts/                # 工具腳本
│   └── check_env.sh        # 環境檢查腳本
├── prd/                    # PRD 文件
├── Makefile                # 統一管理操作
├── TODO.md                 # 待辦事項管理
├── CLAUDE.md               # 本文件
└── README.md               # 使用說明
```

## 開發流程

### 新需求或修改需求開發流程
1. **需求分析階段**
   - 閱讀並分析需求內容
   - 更新 docs/ 中的設計文件（技術設計、架構設計等）
   - 更新或建立對應的 ADR 文件記錄決策

2. **開發階段**
   - 依照設計文件進行開發實作
   - 在 lib/ 目錄實作功能模組
   - 主程式（bandwidth-test.sh）整合各模組
   - 更新 Makefile，確保測試指令正確
   - 建立或更新 test/ 資料夾中的測試腳本

3. **測試階段**
   - 使用 Makefile 執行基本測試 (`make test-basic`)
   - 執行併發測試 (`make test-concurrent`)
   - 執行報表生成測試 (`make test-report`)
   - 執行完整測試流程 (`make test`)
   - 驗證錯誤處理與邊界條件

4. **文件更新階段**
   - 更新 docs/ 中的說明文件
   - 更新 README.md 使用說明
   - 更新 TODO.md，將完成項目移至 Complete 區塊
   - **自動觸發 progress-recorder** 記錄完成狀態

### 程式碼品質檢查
- 執行 ShellCheck 靜態分析
- 確保錯誤處理完善（set -euo pipefail）
- 檢查函數命名與註解完整性
- 驗證參數驗證與輸入檢查
- 測試各種錯誤情境

### 部署檢查清單
- [ ] 依賴工具檢查通過（iperf3, bc, awk）
- [ ] 配置檔案範例完整
- [ ] Makefile 測試流程執行成功
- [ ] 錯誤處理機制完善
- [ ] 日誌記錄功能正常
- [ ] 報表生成格式正確
- [ ] 信號處理與清理機制正常
- [ ] 使用文件（README.md）完整
- [ ] 測試腳本建立完成

## 專案特定配置

### 網路效能測試工具相關
- 支援 iperf3 和 curl/wget 兩種測試模式
- 實施併發控制機制（GNU Parallel 或背景程序）
- 數據收集採用獨立日誌檔案
- 報表支援多種格式（table/json/csv）
- 實施網路異常偵測與重試機制
- 測試前檢查系統資源可用性

### 測試工具配置
#### iperf3 模式（推薦）
- 使用 iperf3 客戶端連接測試伺服器
- 解析 JSON 格式輸出
- 支援多伺服器併發測試
- 精確的頻寬測量

#### curl/wget 模式（備選）
- 下載大檔案計算速率
- 模擬真實下載場景
- 無需專用測試伺服器
- 適合 HTTP/HTTPS 測試

### 併發控制策略
- 使用背景程序(&)實現併發
- 命名管道(FIFO)或檔案進行程序間通訊
- trap 處理 SIGINT/SIGTERM 確保清理
- 支援最大併發數限制
- 程序池管理避免資源耗盡

### 報表格式
- **Table**: 表格格式，易於閱讀
- **JSON**: 結構化數據，便於程式處理
- **CSV**: 試算表相容，便於分析
- 包含執行緒詳情與匯總統計
- 支援歷史測試結果記錄

## 核心功能模組

### 1. 網路測試模組 (lib/network.sh)
```bash
# 核心函數
- run_iperf3_test()      # 執行 iperf3 頻寬測試
- run_curl_test()        # 執行 curl 下載測試
- parse_iperf3_output()  # 解析 iperf3 結果
- parse_curl_output()    # 解析 curl 結果
- monitor_bandwidth()    # 即時頻寬監控
```

### 2. 報表生成模組 (lib/reporter.sh)
```bash
# 核心函數
- generate_summary()     # 生成匯總報表
- format_table_output()  # 表格格式化
- format_json_output()   # JSON 格式輸出
- format_csv_output()    # CSV 格式輸出
- calculate_stats()      # 統計計算（平均、峰值、最低）
```

### 3. 監控模組 (lib/monitor.sh)
```bash
# 核心函數
- show_progress()        # 顯示測試進度
- realtime_display()     # 即時數據顯示
- collect_thread_data()  # 收集執行緒數據
- update_dashboard()     # 更新即時儀表板
```

### 4. 工具函數 (lib/utils.sh)
```bash
# 核心函數
- check_dependencies()   # 檢查依賴工具
- validate_config()      # 驗證配置
- log_message()          # 日誌記錄
- cleanup_temp_files()   # 清理暫存檔案
- parse_arguments()      # 參數解析
- setup_trap()           # 信號處理設定
```

## 配置說明

### servers.conf 範例
```bash
# iperf3 測試伺服器列表
IPERF_SERVERS=(
    "iperf.example.com:5201"
    "speedtest.example.net:5201"
    "test.example.org:5201"
)

# 下載測試 URL
DOWNLOAD_URLS=(
    "http://speedtest.example.com/100mb.bin"
    "http://test.example.net/100mb.bin"
)
```

### settings.conf 範例
```bash
# 測試參數
THREAD_COUNT=10          # 併發執行緒數
TEST_DURATION=60         # 測試時長(秒)
REPORT_INTERVAL=5        # 報告間隔(秒)

# 測試模式
TEST_MODE="iperf3"       # iperf3|curl|wget

# 輸出設定
OUTPUT_FORMAT="table"    # table|json|csv
RESULT_DIR="./results"   # 結果輸出目錄
LOG_LEVEL="INFO"         # DEBUG|INFO|WARN|ERROR

# 進階設定
PARALLEL_ENGINE="jobs"   # jobs|parallel
MAX_RETRIES=3           # 失敗重試次數
TIMEOUT=300             # 超時時間(秒)
ENABLE_REALTIME=true    # 啟用即時監控
```

## 使用範例

### 基本測試
```bash
# 使用預設配置
./bandwidth-test.sh

# 指定執行緒數和時長
./bandwidth-test.sh -t 20 -d 120

# 使用自訂配置檔
./bandwidth-test.sh -c config/mytest.conf
```

### 進階選項
```bash
# 輸出 JSON 格式
./bandwidth-test.sh -o json -f results/test-$(date +%Y%m%d).json

# 啟用詳細日誌
./bandwidth-test.sh -v -l logs/test.log

# 僅測試特定伺服器
./bandwidth-test.sh -s "iperf.example.com:5201"

# 持續測試模式
./bandwidth-test.sh -d 3600 -i 60  # 測試1小時，每60秒報告

# 使用 curl 模式
./bandwidth-test.sh -m curl -t 10

# 指定最大重試次數
./bandwidth-test.sh -r 5
```

## 開發里程碑

### Phase 1: 基礎架構 ✓
- [x] 專案結構建立
- [x] PRD 文件完成
- [x] CLAUDE.md 配置
- [ ] Makefile 基礎框架
- [ ] 依賴檢查腳本

### Phase 2: 核心功能
- [ ] iperf3 單執行緒測試實作
- [ ] curl/wget 下載測試實作
- [ ] 併發執行緒管理機制
- [ ] 數據收集與解析
- [ ] 基礎報表生成

### Phase 3: 進階功能
- [ ] 即時監控顯示
- [ ] 多格式報表輸出（JSON/CSV）
- [ ] 錯誤處理與重試機制
- [ ] 日誌系統完善
- [ ] 配置檔案支援

### Phase 4: 測試與優化
- [ ] 基本功能測試腳本
- [ ] 併發測試腳本
- [ ] 錯誤場景測試
- [ ] 效能優化
- [ ] 文件完善（README.md）

## 技術決策

### 決策 1: 測試工具選擇
**選擇**: iperf3 作為主要測試工具，curl/wget 作為備選
**理由**:
- iperf3 專為頻寬測試設計，精確度高
- JSON 輸出易於解析
- curl/wget 適合無 iperf3 伺服器的環境
- 兩種模式可互補

### 決策 2: 併發控制方式
**選擇**: 使用背景程序(&)實現併發，可選支援 GNU Parallel
**理由**:
- 背景程序是 Bash 原生功能，相容性好
- GNU Parallel 需額外安裝，但控制更精細
- 提供兩種選項增加靈活性

### 決策 3: 數據收集方式
**選擇**: 每個執行緒輸出至獨立日誌檔，主程序定期讀取
**理由**:
- 避免併發寫入衝突
- 便於事後分析單一執行緒行為
- 支援即時監控與事後報表生成

### 決策 4: 報表格式
**選擇**: 支援 table/json/csv 三種格式
**理由**:
- table 格式易於人類閱讀
- json 格式便於程式處理
- csv 格式可匯入試算表分析

## 注意事項

### 網路測試
- 確保測試伺服器可用且穩定
- 注意防火牆與網路策略限制
- 避免在生產時段進行大規模測試
- 測試會產生實際網路流量，注意流量成本

### 系統資源
- 高併發測試會消耗較多系統資源
- 建議先小規模測試驗證環境
- 監控 CPU 和記憶體使用情況
- 避免併發數超過系統處理能力

### 數據準確性
- 網路波動會影響測試結果
- 建議多次測試取平均值
- 選擇網路穩定時段進行測試
- 記錄測試環境與條件

### 安全性
- 僅連接受信任的測試伺服器
- 驗證下載 URL 的安全性
- 注意日誌檔案可能包含敏感資訊
- 定期清理暫存與日誌檔案

## 關鍵提醒

⚠️ **重要**: 任何架構決策、技術選型、重要問題解決都必須立即使用 progress-recorder 記錄

🔄 **持續改進**: 定期使用 /recap 指令回顧專案狀態和待辦事項

📋 **文件更新**: 有任何重構或新增功能，請同步更新 PRD 與相關文件

🧪 **測試優先**: 每個功能實作後立即建立對應測試腳本

📊 **效能監控**: 注意腳本效能，避免過度消耗系統資源

---
*此配置檔由 /claude-init 根據 PRD 檔案 prd/bandwidth-testing-tool-bash.md 自動生成*
*生成時間: 2025-10-01*
