# 使用範例與最佳實踐

本文件提供頻寬測試工具的詳細使用範例與最佳實踐指南。

## 目錄

- [快速開始](#快速開始)
- [基本使用](#基本使用)
- [進階配置](#進階配置)
- [實際場景](#實際場景)
- [效能優化](#效能優化)
- [疑難排解](#疑難排解)

## 快速開始

### 1. 最簡單的測試

```bash
# 使用預設配置（10 執行緒，60 秒）
./bandwidth-test.sh
```

### 2. 快速測試

```bash
# 3 執行緒，10 秒快速測試
./bandwidth-test.sh -t 3 -d 10
```

### 3. 示範模式

```bash
# 使用 Makefile 執行示範
make run-demo
```

## 基本使用

### 指定執行緒數與時長

```bash
# 20 個執行緒，測試 120 秒
./bandwidth-test.sh -t 20 -d 120

# 50 個執行緒，測試 5 分鐘
./bandwidth-test.sh -t 50 -d 300
```

### 選擇測試模式

```bash
# 使用 iperf3 模式
./bandwidth-test.sh -m iperf3 -t 10 -d 60

# 使用 curl 下載測試
./bandwidth-test.sh -m curl -t 5 -d 30

# 自動選擇可用工具
./bandwidth-test.sh -m auto
```

### 指定測試伺服器

```bash
# 測試特定 iperf3 伺服器
./bandwidth-test.sh -s iperf.example.com:5201 -m iperf3

# 測試特定下載 URL
./bandwidth-test.sh -s "http://speedtest.example.com/100mb.bin" -m curl
```

### 輸出格式

```bash
# 表格格式（預設）
./bandwidth-test.sh -o table

# JSON 格式
./bandwidth-test.sh -o json -f results/test-$(date +%Y%m%d).json

# CSV 格式
./bandwidth-test.sh -o csv -f results/test-$(date +%Y%m%d).csv
```

## 進階配置

### 使用自訂配置檔

1. **複製範例配置**

```bash
cp config/settings.conf config/mytest.conf
```

2. **編輯配置**

```bash
# 編輯 config/mytest.conf
THREAD_COUNT=30
TEST_DURATION=180
OUTPUT_FORMAT="json"
LOG_LEVEL=0  # DEBUG 級別
```

3. **使用配置執行**

```bash
./bandwidth-test.sh -c config/mytest.conf
```

### 詳細日誌

```bash
# 啟用詳細輸出並儲存日誌
./bandwidth-test.sh -v -l logs/detailed-$(date +%Y%m%d-%H%M%S).log

# 或設定日誌級別
./bandwidth-test.sh -v  # 會自動設為 DEBUG 級別
```

### Dry Run 模式

```bash
# 測試配置而不實際執行
./bandwidth-test.sh --dry-run -t 50 -d 600

# 檢查參數是否正確
./bandwidth-test.sh --dry-run -c config/mytest.conf
```

## 實際場景

### 場景 1: 機房頻寬驗收測試

**需求**: 驗證新機房的 10Gbps 對外頻寬

```bash
# 大量執行緒長時間測試
./bandwidth-test.sh \
    -t 50 \
    -d 600 \
    -m iperf3 \
    -o json \
    -f results/datacenter-acceptance-$(date +%Y%m%d).json \
    -v \
    -l logs/datacenter-test-$(date +%Y%m%d).log

# 查看結果
cat results/datacenter-acceptance-*.json | jq '.total_mbps'
```

### 場景 2: 網路效能基準測試

**需求**: 建立每日效能基準

```bash
#!/bin/bash
# daily-benchmark.sh

DATE=$(date +%Y%m%d)

./bandwidth-test.sh \
    -t 10 \
    -d 60 \
    -o csv \
    -f results/benchmark-$DATE.csv

# 附加到歷史記錄
echo "$DATE,$(jq -r '.total_mbps' results/bandwidth-test-*.json | tail -1)" \
    >> results/historical-benchmark.csv
```

### 場景 3: 故障排查

**需求**: 診斷網路連線問題

```bash
# 小規模快速測試
./bandwidth-test.sh -t 3 -d 10 -v

# 針對特定伺服器測試
./bandwidth-test.sh \
    -s problem-server.example.com:5201 \
    -m iperf3 \
    -t 5 \
    -d 30 \
    -v \
    -l logs/troubleshoot-$(date +%Y%m%d-%H%M%S).log
```

### 場景 4: CDN 效能比較

**需求**: 比較不同 CDN 的下載速度

```bash
# 測試 CDN A
./bandwidth-test.sh \
    -s "http://cdn-a.example.com/testfile.bin" \
    -m curl \
    -t 10 \
    -d 60 \
    -f results/cdn-a-test.json

# 測試 CDN B
./bandwidth-test.sh \
    -s "http://cdn-b.example.com/testfile.bin" \
    -m curl \
    -t 10 \
    -d 60 \
    -f results/cdn-b-test.json

# 比較結果
echo "CDN A: $(jq -r '.total_mbps' results/cdn-a-test.json) Mbps"
echo "CDN B: $(jq -r '.total_mbps' results/cdn-b-test.json) Mbps"
```

## 效能優化

### 選擇適當的執行緒數

```bash
# CPU 核心數的 2-4 倍通常是最佳選擇
CORES=$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)
THREADS=$((CORES * 2))

./bandwidth-test.sh -t $THREADS -d 60
```

### 避免系統過載

```bash
# 在 settings.conf 中設定
MAX_CONCURRENT=50  # 限制最大併發數
CPU_WARNING_THRESHOLD=80  # CPU 警告閾值
MEMORY_WARNING_THRESHOLD=80  # 記憶體警告閾值
```

### 網路穩定時段測試

```bash
# 設定 cron job 在凌晨執行
# crontab -e
# 0 2 * * * /path/to/bandwidth-test.sh -t 20 -d 300 -f /path/to/results/nightly-test.json
```

## 報表分析

### 解讀表格報表

```
╔════════════════════════════════════════════════════════════╗
║              頻寬測試報表                                  ║
╠════════════════════════════════════════════════════════════╣
║ 測試時間: 2025-10-01 14:30:00                             ║
║ 執行緒數: 10                                               ║
╠════════════════════════════════════════════════════════════╣
║  匯總統計                                                  ║
╠════════════════════════════════════════════════════════════╣
║ 總頻寬:   1253.4 Mbps    ← 所有執行緒的頻寬總和           ║
║ 平均頻寬: 125.34 Mbps/thread  ← 每個執行緒的平均速度      ║
║ 最大頻寬: 145.2 Mbps     ← 單一執行緒的最高速度           ║
║ 最小頻寬: 98.3 Mbps      ← 單一執行緒的最低速度           ║
╚════════════════════════════════════════════════════════════╝
```

**評估標準**:
- 變異度 < 20%: 優秀，網路穩定
- 變異度 20-50%: 普通，有些波動
- 變異度 > 50%: 不穩定，需要調查

### 使用 jq 分析 JSON 結果

```bash
# 提取總頻寬
jq -r '.total_mbps' results/test.json

# 找出最慢的執行緒
jq -r '.threads | sort_by(.mbps) | .[0]' results/test.json

# 計算中位數
jq -r '[.threads[].mbps] | sort | .[length/2]' results/test.json

# 找出超過閾值的執行緒
jq -r '.threads[] | select(.mbps > 150) | .thread_id' results/test.json
```

## 疑難排解

### 問題: 找不到測試工具

**症狀**: `錯誤: 沒有可用的測試工具`

**解決方案**:
```bash
# 檢查環境
make check-deps

# 安裝 iperf3
sudo apt-get install iperf3  # Ubuntu/Debian
brew install iperf3          # macOS
```

### 問題: 連線失敗

**症狀**: `測試失敗，已達最大重試次數`

**解決方案**:
```bash
# 1. 檢查網路連線
ping -c 3 iperf.example.com

# 2. 檢查防火牆
telnet iperf.example.com 5201

# 3. 使用其他伺服器
./bandwidth-test.sh -s alternative-server.com:5201

# 4. 增加重試次數
./bandwidth-test.sh -r 5  # 5 次重試
```

### 問題: 系統資源不足

**症狀**: 系統變慢或測試卡住

**解決方案**:
```bash
# 減少執行緒數
./bandwidth-test.sh -t 5 -d 30

# 在 settings.conf 中設定限制
MAX_CONCURRENT=20
```

### 問題: 測試結果不準確

**可能原因**:
1. 網路波動
2. 伺服器限制
3. 測試時長太短

**解決方案**:
```bash
# 延長測試時間
./bandwidth-test.sh -t 10 -d 300

# 多次測試取平均
for i in {1..3}; do
    ./bandwidth-test.sh -t 10 -d 60 -f results/test-$i.json
done

# 計算平均值
jq -s 'map(.total_mbps) | add / length' results/test-*.json
```

## 最佳實踐

### 1. 測試前準備

- ✓ 使用 `make check-deps` 檢查環境
- ✓ 確認網路穩定時段
- ✓ 關閉其他網路密集應用
- ✓ 先進行小規模測試

### 2. 測試執行

- ✓ 使用適當的執行緒數（不要過多）
- ✓ 測試時長至少 60 秒
- ✓ 啟用日誌記錄（`-v -l`）
- ✓ 儲存結果到檔案

### 3. 結果分析

- ✓ 檢查變異度
- ✓ 多次測試取平均
- ✓ 記錄測試環境與條件
- ✓ 建立歷史基準

### 4. 定期監控

```bash
# 建立監控腳本
cat > monitor-bandwidth.sh << 'EOF'
#!/bin/bash
DATE=$(date +%Y%m%d)
./bandwidth-test.sh -t 10 -d 60 -o json -f "results/daily-$DATE.json"

# 檢查是否低於閾值
MBPS=$(jq -r '.total_mbps' "results/daily-$DATE.json")
THRESHOLD=900

if (( $(echo "$MBPS < $THRESHOLD" | bc -l) )); then
    echo "警告: 頻寬低於閾值 ($MBPS < $THRESHOLD)"
    # 發送告警...
fi
EOF

chmod +x monitor-bandwidth.sh
```

## 自動化範例

### 每日測試腳本

```bash
#!/bin/bash
# daily-test.sh

LOG_DIR="logs/daily"
RESULT_DIR="results/daily"
mkdir -p "$LOG_DIR" "$RESULT_DIR"

DATE=$(date +%Y%m%d)
TIME=$(date +%H%M%S)

./bandwidth-test.sh \
    -t 10 \
    -d 60 \
    -o json \
    -f "$RESULT_DIR/test-$DATE-$TIME.json" \
    -l "$LOG_DIR/test-$DATE-$TIME.log"

# 清理 30 天前的舊檔案
find "$LOG_DIR" -name "*.log" -mtime +30 -delete
find "$RESULT_DIR" -name "*.json" -mtime +30 -delete
```

### 批次測試多個伺服器

```bash
#!/bin/bash
# batch-test.sh

SERVERS=(
    "server1.example.com:5201"
    "server2.example.com:5201"
    "server3.example.com:5201"
)

for server in "${SERVERS[@]}"; do
    echo "測試伺服器: $server"

    SERVER_NAME=$(echo "$server" | cut -d: -f1)

    ./bandwidth-test.sh \
        -s "$server" \
        -m iperf3 \
        -t 5 \
        -d 30 \
        -f "results/server-${SERVER_NAME}-$(date +%Y%m%d).json"

    sleep 5  # 間隔 5 秒
done

echo "批次測試完成"
```

---

**提示**: 更多資訊請參閱 [README.md](../README.md) 和 [CLAUDE.md](../CLAUDE.md)
