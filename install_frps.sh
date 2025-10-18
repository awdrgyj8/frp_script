#!/bin/bash
# ==========================================
#  FRPS Auto Install Script
#  Author: Zhenyuan
# ==========================================

set -e

# --- 權限檢查 ---
if [ "$EUID" -ne 0 ]; then
  echo "❌ 請以 root 權限執行此腳本！"
  echo "👉 請執行：sudo $0"
  exit 1
fi

INSTALL_DIR="/opt/frps"
SERVICE_FILE="/etc/systemd/system/frps.service"
CONFIG_FILE="$INSTALL_DIR/frps.toml"

# --- 取得最新版本 ---
echo "📦 檢查 FRP 最新版本..."
FRP_VERSION=$(curl -s https://api.github.com/repos/fatedier/frp/releases/latest | grep tag_name | cut -d '"' -f4 | sed 's/v//')

if [ -z "$FRP_VERSION" ]; then
    echo "❌ 無法獲取 FRP 最新版本號，請檢查網路。"
    exit 1
fi

echo "✅ 最新版本: v$FRP_VERSION"

# --- 隨機 port 與 token ---
BIND_PORT=$((RANDOM % 64535 + 1000))
TOKEN=$(cat /dev/urandom | tr -dc A-Za-z0-9 | head -c 20)

# --- 建立目錄 ---
mkdir -p $INSTALL_DIR
cd /opt

# --- 下載並解壓 ---
echo "⬇️ 下載 FRP v$FRP_VERSION ..."
wget -q https://github.com/fatedier/frp/releases/download/v${FRP_VERSION}/frp_${FRP_VERSION}_linux_amd64.tar.gz

echo "📂 解壓中..."
tar -zxf frp_${FRP_VERSION}_linux_amd64.tar.gz
rm -f frp_${FRP_VERSION}_linux_amd64.tar.gz

# --- 移動檔案 ---
mv frp_${FRP_VERSION}_linux_amd64/frps* $INSTALL_DIR/
rm -f $INSTALL_DIR/frpc*  # 刪除 frpc
rm -rf frp_${FRP_VERSION}_linux_amd64

# --- 建立新版 config.toml ---
echo "📝 建立 config.toml"
cat <<EOF > $CONFIG_FILE
bindAddr = "0.0.0.0"
bindPort = $BIND_PORT

auth.method = "token"
auth.token  = "$TOKEN"
EOF

# --- 建立 systemd ---
echo "⚙️ 建立 systemd 服務檔案"
cat <<EOF > $SERVICE_FILE
[Unit]
Description=FRP Server (frps)
After=network.target

[Service]
Type=simple
ExecStart=$INSTALL_DIR/frps -c $CONFIG_FILE
Restart=on-failure
RestartSec=5s
User=root

[Install]
WantedBy=multi-user.target
EOF

chmod +x $INSTALL_DIR/frps
chmod 644 $SERVICE_FILE

# --- 啟用與啟動 ---
echo "🚀 啟動並設定開機自動啟動 frps ..."
systemctl daemon-reload
systemctl enable frps
systemctl start frps

# --- 結果輸出 ---
echo "--------------------------------"
echo "✅ FRPS 安裝完成！"
echo "版本: v$FRP_VERSION"
echo "配置檔: $CONFIG_FILE"
echo "bindPort: $BIND_PORT"
echo "Token: $TOKEN"
echo "啟動指令: systemctl start frps"
echo "查看狀態: systemctl status frps"
echo "--------------------------------"
