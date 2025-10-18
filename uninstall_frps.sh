#!/bin/bash
# ==========================================
#  FRPS Uninstall Script
#  Author: Zhenyuan
# ==========================================

set -e

INSTALL_DIR="/opt/frps"
SERVICE_FILE="/etc/systemd/system/frps.service"

# --- 權限檢查 ---
if [ "$EUID" -ne 0 ]; then
  echo "❌ 請以 root 權限執行此腳本！"
  echo "👉 請執行：sudo $0"
  exit 1
fi

echo "🧹 開始解除安裝 FRPS ..."
echo "--------------------------------"

# --- 停止服務 ---
if systemctl is-active --quiet frps; then
  echo "⏹ 停止 frps 服務..."
  systemctl stop frps
fi

# --- 取消開機自啟動 ---
if systemctl is-enabled --quiet frps; then
  echo "🔧 取消開機自啟動..."
  systemctl disable frps
fi

# --- 移除 systemd 服務檔 ---
if [ -f "$SERVICE_FILE" ]; then
  echo "🗑 移除 systemd 服務檔案..."
  rm -f "$SERVICE_FILE"
  systemctl daemon-reload
fi

# --- 移除安裝目錄 ---
if [ -d "$INSTALL_DIR" ]; then
  echo "🧾 移除安裝目錄: $INSTALL_DIR"
  rm -rf "$INSTALL_DIR"
fi

# --- 檢查執行檔是否仍存在於 /usr/local/bin 或其他地方 ---
if [ -f "/usr/local/bin/frps" ]; then
  echo "🧩 移除多餘執行檔 /usr/local/bin/frps"
  rm -f /usr/local/bin/frps
fi

# --- 清理 journal 日誌（可選）---
echo "🧼 清理 systemd 日誌 (可選步驟)"
journalctl --vacuum-time=1d >/dev/null 2>&1 || true

echo "--------------------------------"
echo "✅ FRPS 已成功解除安裝！"
echo "所有相關檔案與服務已刪除。"
echo "如需重新安裝，可重新執行 install_frps.sh"
echo "--------------------------------"
