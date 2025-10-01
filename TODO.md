# TODO

待辦事項列表，使用 `[ ]` 標記未完成項目

## Phase 1: 基礎架構

- [x] 建立 Makefile 框架
- [x] 實作工具函數庫 (lib/utils.sh)
- [x] 實作配置檔案範例 (config/servers.conf, config/settings.conf)
- [x] 建立主程式框架 (bandwidth-test.sh)

## Phase 2: 核心功能

- [x] 實作 iperf3 單執行緒測試 (lib/network.sh)
- [x] 實作 curl/wget 下載測試 (lib/network.sh)
- [x] 實作併發執行緒管理機制
- [x] 實作數據收集與解析功能
- [x] 實作基礎報表生成 (lib/reporter.sh - table 格式)

## Phase 3: 進階功能

- [x] 實作即時監控模組 (lib/monitor.sh)
- [x] 實作 JSON 格式報表輸出
- [x] 實作 CSV 格式報表輸出
- [x] 實作錯誤處理與重試機制
- [x] 實作日誌系統完善

## Phase 4: 測試與文件

- [x] 建立基本功能測試腳本 (test/test-basic.sh)
- [ ] 建立併發測試腳本 (test/test-concurrent.sh)
- [ ] 建立報表測試腳本 (test/test-report.sh)
- [x] 撰寫完整的 README.md
- [x] 建立使用範例與最佳實踐文件

---

# Complete

已完成的項目，使用 `[x]` 標記，並附上完成時間

## 已完成項目

- [x] 專案目錄結構建立 - 完成時間: 2025-10-01
- [x] PRD 文件生成 - 完成時間: 2025-10-01
- [x] CLAUDE.md 配置文件生成 - 完成時間: 2025-10-01
- [x] .gitignore 文件建立 - 完成時間: 2025-10-01
- [x] 環境檢查腳本 (scripts/check_env.sh) - 完成時間: 2025-10-01
- [x] 初始 ADR 文件 (docs/decisions/0001-project-initialization.md) - 完成時間: 2025-10-01
- [x] 建立 Makefile 框架 - 完成時間: 2025-10-01
- [x] 實作工具函數庫 (lib/utils.sh) - 完成時間: 2025-10-01
- [x] 實作配置檔案範例 (config/servers.conf, config/settings.conf) - 完成時間: 2025-10-01
- [x] 建立主程式框架 (bandwidth-test.sh) - 完成時間: 2025-10-01
- [x] 實作 iperf3 單執行緒測試 (lib/network.sh) - 完成時間: 2025-10-01
- [x] 實作 curl/wget 下載測試 (lib/network.sh) - 完成時間: 2025-10-01
- [x] 實作併發執行緒管理機制 (lib/concurrent.sh) - 完成時間: 2025-10-01
- [x] 實作數據收集與解析功能 (lib/concurrent.sh) - 完成時間: 2025-10-01
- [x] 實作基礎報表生成 (lib/reporter.sh - table/json/csv 格式) - 完成時間: 2025-10-01
- [x] 實作即時監控模組 (lib/monitor.sh) - 完成時間: 2025-10-01
- [x] 實作錯誤處理與重試機制 (lib/network.sh) - 完成時間: 2025-10-01
- [x] 實作日誌系統完善 (lib/utils.sh) - 完成時間: 2025-10-01
- [x] 撰寫完整的 README.md - 完成時間: 2025-10-01
- [x] 建立使用範例與最佳實踐文件 (docs/USAGE_EXAMPLES.md) - 完成時間: 2025-10-01
