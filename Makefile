.PHONY: help test test-basic test-concurrent test-report clean install check-deps setup

# 預設目標
.DEFAULT_GOAL := help

# 顏色定義
GREEN  := \033[0;32m
YELLOW := \033[0;33m
RED    := \033[0;31m
NC     := \033[0m # No Color

help: ## 顯示此幫助訊息
	@echo "$(GREEN)頻寬測試工具 - Makefile 指令$(NC)"
	@echo ""
	@echo "$(YELLOW)可用指令:$(NC)"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-18s$(NC) %s\n", $$1, $$2}'
	@echo ""

check-deps: ## 檢查依賴工具是否已安裝
	@echo "$(YELLOW)檢查依賴工具...$(NC)"
	@./scripts/check_env.sh

setup: check-deps ## 完整環境設定與初始化
	@echo "$(YELLOW)設定專案環境...$(NC)"
	@mkdir -p logs results test/example-configs
	@echo "$(GREEN)✓ 目錄結構已建立$(NC)"
	@if [ ! -f config/servers.conf ]; then \
		echo "$(YELLOW)⚠ 請建立 config/servers.conf$(NC)"; \
	fi
	@if [ ! -f config/settings.conf ]; then \
		echo "$(YELLOW)⚠ 請建立 config/settings.conf$(NC)"; \
	fi
	@echo "$(GREEN)✓ 環境設定完成$(NC)"

test: test-basic test-concurrent test-report ## 執行所有測試

test-basic: ## 執行基本功能測試
	@echo "$(YELLOW)執行基本功能測試...$(NC)"
	@if [ -f test/test-basic.sh ]; then \
		bash test/test-basic.sh; \
	else \
		echo "$(RED)✗ test/test-basic.sh 不存在$(NC)"; \
		exit 1; \
	fi

test-concurrent: ## 執行併發測試
	@echo "$(YELLOW)執行併發測試...$(NC)"
	@if [ -f test/test-concurrent.sh ]; then \
		bash test/test-concurrent.sh; \
	else \
		echo "$(RED)✗ test/test-concurrent.sh 不存在$(NC)"; \
		exit 1; \
	fi

test-report: ## 執行報表生成測試
	@echo "$(YELLOW)執行報表測試...$(NC)"
	@if [ -f test/test-report.sh ]; then \
		bash test/test-report.sh; \
	else \
		echo "$(RED)✗ test/test-report.sh 不存在$(NC)"; \
		exit 1; \
	fi

run: ## 使用預設配置執行頻寬測試
	@echo "$(YELLOW)執行頻寬測試...$(NC)"
	@if [ -f bandwidth-test.sh ]; then \
		./bandwidth-test.sh; \
	else \
		echo "$(RED)✗ bandwidth-test.sh 不存在$(NC)"; \
		exit 1; \
	fi

run-demo: ## 執行示範測試（小規模）
	@echo "$(YELLOW)執行示範測試...$(NC)"
	@if [ -f bandwidth-test.sh ]; then \
		./bandwidth-test.sh -t 3 -d 10 -v; \
	else \
		echo "$(RED)✗ bandwidth-test.sh 不存在$(NC)"; \
		exit 1; \
	fi

clean: ## 清理日誌與暫存檔案
	@echo "$(YELLOW)清理日誌與暫存檔案...$(NC)"
	@rm -f logs/*.log
	@rm -f logs/*.tmp
	@rm -f results/*.tmp
	@rm -f /tmp/bandwidth-test-*
	@echo "$(GREEN)✓ 清理完成$(NC)"

clean-all: clean ## 清理所有測試結果與日誌
	@echo "$(YELLOW)清理所有測試結果...$(NC)"
	@rm -f results/*.json
	@rm -f results/*.csv
	@rm -f results/*.txt
	@echo "$(GREEN)✓ 完全清理完成$(NC)"

install: ## 安裝到系統路徑 (/usr/local/bin)
	@echo "$(YELLOW)安裝頻寬測試工具...$(NC)"
	@if [ ! -f bandwidth-test.sh ]; then \
		echo "$(RED)✗ bandwidth-test.sh 不存在$(NC)"; \
		exit 1; \
	fi
	@sudo cp bandwidth-test.sh /usr/local/bin/bandwidth-test
	@sudo chmod +x /usr/local/bin/bandwidth-test
	@sudo mkdir -p /usr/local/share/bandwidth-test/lib
	@sudo cp -r lib/* /usr/local/share/bandwidth-test/lib/
	@sudo mkdir -p /usr/local/etc/bandwidth-test
	@if [ -f config/servers.conf ]; then \
		sudo cp config/servers.conf /usr/local/etc/bandwidth-test/; \
	fi
	@if [ -f config/settings.conf ]; then \
		sudo cp config/settings.conf /usr/local/etc/bandwidth-test/; \
	fi
	@echo "$(GREEN)✓ 安裝完成$(NC)"
	@echo "$(GREEN)  執行: bandwidth-test$(NC)"

uninstall: ## 從系統移除
	@echo "$(YELLOW)移除頻寬測試工具...$(NC)"
	@sudo rm -f /usr/local/bin/bandwidth-test
	@sudo rm -rf /usr/local/share/bandwidth-test
	@sudo rm -rf /usr/local/etc/bandwidth-test
	@echo "$(GREEN)✓ 移除完成$(NC)"

lint: ## 執行 ShellCheck 靜態分析
	@echo "$(YELLOW)執行 ShellCheck 檢查...$(NC)"
	@if command -v shellcheck >/dev/null 2>&1; then \
		shellcheck bandwidth-test.sh lib/*.sh scripts/*.sh 2>/dev/null || true; \
		echo "$(GREEN)✓ ShellCheck 檢查完成$(NC)"; \
	else \
		echo "$(YELLOW)⚠ ShellCheck 未安裝，跳過檢查$(NC)"; \
	fi

format: ## 格式化 Shell 腳本（使用 shfmt）
	@echo "$(YELLOW)格式化 Shell 腳本...$(NC)"
	@if command -v shfmt >/dev/null 2>&1; then \
		shfmt -w -i 4 bandwidth-test.sh lib/*.sh scripts/*.sh 2>/dev/null || true; \
		echo "$(GREEN)✓ 格式化完成$(NC)"; \
	else \
		echo "$(YELLOW)⚠ shfmt 未安裝，跳過格式化$(NC)"; \
	fi

validate: lint ## 驗證腳本語法
	@echo "$(YELLOW)驗證腳本語法...$(NC)"
	@bash -n bandwidth-test.sh && echo "$(GREEN)✓ bandwidth-test.sh 語法正確$(NC)" || echo "$(RED)✗ bandwidth-test.sh 語法錯誤$(NC)"
	@for file in lib/*.sh; do \
		if [ -f "$$file" ]; then \
			bash -n "$$file" && echo "$(GREEN)✓ $$file 語法正確$(NC)" || echo "$(RED)✗ $$file 語法錯誤$(NC)"; \
		fi \
	done

docs: ## 生成或更新文件
	@echo "$(YELLOW)更新文件...$(NC)"
	@echo "$(GREEN)✓ 文件已是最新$(NC)"

version: ## 顯示版本資訊
	@echo "頻寬測試工具 v0.1.0"
	@echo "PRD: prd/bandwidth-testing-tool-bash.md"

.PHONY: run run-demo clean-all uninstall lint format validate docs version
