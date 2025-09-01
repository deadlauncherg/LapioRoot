#!/bin/bash
set -e

# --- STEP 1: Switch to root if needed ---
if [ "$EUID" -ne 0 ]; then
    echo "Switching to root..."
    sudo su -c "bash $0"
    exit
fi

echo "[1/8] Updating system..."
apt update -y && apt upgrade -y

echo "[2/8] Installing Docker + Docker Compose..."
apt install -y docker.io docker-compose curl git

echo "[3/8] Cloning your Pterodactyl fork..."
if [ ! -d "docker-pterodactyl-panel" ]; then
    git clone https://github.com/deadlauncherg/sandbox-panel docker-pterodactyl-panel
fi
cd docker-pterodactyl-panel

echo "[4/8] Starting Pterodactyl Panel..."
docker-compose up -d
sleep 15

echo "[5/8] Creating first panel user..."
docker exec -it docker-pterodactyl-panel_php-fpm_1 php artisan p:user:make

cd ..

echo "[6/8] Running Debian VM..."
docker run -it --rm \
  -v "$PWD/vmdata:/vmdata" \
  -e RAM=7900 \
  -e CPU=3 \
  -e DISK_SIZE=100G \
  lapiogaming/debian-vm &

echo "[7/8] Installing Ngrok..."
curl -sSL https://ngrok-agent.s3.amazonaws.com/ngrok.asc \
  | tee /etc/apt/trusted.gpg.d/ngrok.asc >/dev/null
echo "deb https://ngrok-agent.s3.amazonaws.com bookworm main" \
  | tee /etc/apt/sources.list.d/ngrok.list
apt update -y
apt install -y ngrok

echo "[8/8] Installing and running sshx..."
curl -sSf https://sshx.io/get | sh -s run

echo "✅ All setup finished!"
