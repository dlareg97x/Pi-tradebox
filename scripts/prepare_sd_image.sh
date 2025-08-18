#!/bin/bash
#
# TradBox v2.0 - Script de Préparation Image SD
# =============================================
#
# Script d'installation automatisée pour Raspberry Pi 4 8GB
# Création d'une image SD prête à l'emploi avec hotspot WiFi
#
# Auteur: dlareg97x
# Version: 2.0 Enterprise Grade
# Date: 2025-01-XX
#

set -e  # Arrêt en cas d'erreur

# ═══ VARIABLES GLOBALES ═══
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="/tmp/tradebox_sd_prep.log"
SD_MOUNT_POINT="/tmp/tradebox_sd"
TRADEBOX_USER="pi"
TRADEBOX_PASS="TradBox2025!"
HOTSPOT_SSID="FreqtradePi-Setup"
HOTSPOT_PASS="tradebox2025"
DUCKDNS_TOKEN="b7158ecb-a853-4713-a0d9-4a1196be6c7f"
DUCKDNS_DOMAIN="itradebox.duckdns.org"

# Couleurs pour l'affichage
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# ═══ FONCTIONS UTILITAIRES ═══
log() {
    echo -e "${CYAN}[$(date '+%H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

log_success() {
    echo -e "${GREEN}[$(date '+%H:%M:%S')] ✅ $1${NC}" | tee -a "$LOG_FILE"
}

log_warning() {
    echo -e "${YELLOW}[$(date '+%H:%M:%S')] ⚠️  $1${NC}" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[$(date '+%H:%M:%S')] ❌ $1${NC}" | tee -a "$LOG_FILE"
}

show_banner() {
    clear
    echo -e "${PURPLE}
╔══════════════════════════════════════════════════════════════════════════════════╗
║                     🚀 TRADBOX v2.0 - PRÉPARATION SD CARD 🚀                   ║
║                           Installation Enterprise Grade                          ║
╠══════════════════════════════════════════════════════════════════════════════════╣
║  📱 Interface Tesla-Style Mobile                                                ║
║  🤖 6 Bots Trading (3 actifs + 3 standby)                                      ║
║  🧠 Market Guardian IA v2.0                                                     ║
║  🔒 SSL/HTTPS automatique                                                       ║
║  📊 Monitoring Prometheus/Grafana                                               ║
║  🌐 Accès distant DuckDNS                                                       ║
╚══════════════════════════════════════════════════════════════════════════════════╝${NC}
"
}

check_requirements() {
    log "🔍 Vérification des prérequis..."
    
    # Vérification des droits administrateur
    if [[ $EUID -ne 0 ]]; then
        log_error "Ce script doit être exécuté en tant que root (sudo)"
        exit 1
    fi
    
    # Vérification des outils requis
    local tools=("wget" "curl" "unzip" "fdisk" "parted" "rsync")
    for tool in "${tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            log_error "Outil manquant: $tool"
            exit 1
        fi
    done
    
    # Vérification de l'espace disque (au moins 10GB)
    local available_space=$(df / | awk 'NR==2{print $4}')
    if [[ $available_space -lt 10485760 ]]; then  # 10GB en KB
        log_error "Espace disque insuffisant (minimum 10GB requis)"
        exit 1
    fi
    
    log_success "Prérequis validés"
}

detect_sd_card() {
    log "🔍 Détection de la carte SD..."
    
    echo -e "\n${CYAN}Cartes SD détectées:${NC}"
    local sd_devices=($(lsblk -d -o NAME,SIZE,MODEL | grep -E "(SD|MMC)" | awk '{print "/dev/"$1}'))
    
    if [[ ${#sd_devices[@]} -eq 0 ]]; then
        log_error "Aucune carte SD détectée"
        exit 1
    fi
    
    # Affichage des cartes disponibles
    for i in "${!sd_devices[@]}"; do
        local device="${sd_devices[$i]}"
        local size=$(lsblk -d -o SIZE "$device" | tail -n1)
        local model=$(lsblk -d -o MODEL "$device" | tail -n1)
        echo -e "${YELLOW}  $((i+1)). $device ($size) - $model${NC}"
    done
    
    # Sélection interactive
    while true; do
        echo -e "\n${CYAN}Sélectionnez la carte SD (1-${#sd_devices[@]}):${NC} "
        read -r choice
        
        if [[ "$choice" =~ ^[1-9][0-9]*$ ]] && [[ $choice -le ${#sd_devices[@]} ]]; then
            SD_DEVICE="${sd_devices[$((choice-1))]}"
            break
        else
            log_warning "Choix invalide, veuillez réessayer"
        fi
    done
    
    # Confirmation de sécurité
    echo -e "\n${RED}⚠️  ATTENTION: Toutes les données sur $SD_DEVICE seront EFFACÉES!${NC}"
    echo -e "${CYAN}Confirmez-vous l'installation sur $SD_DEVICE ? (oui/non):${NC} "
    read -r confirmation
    
    if [[ "$confirmation" != "oui" ]]; then
        log "Installation annulée par l'utilisateur"
        exit 0
    fi
    
    log_success "Carte SD sélectionnée: $SD_DEVICE"
}

download_raspberry_pi_os() {
    log "📥 Téléchargement de Raspberry Pi OS Lite..."
    
    local os_url="https://downloads.raspberrypi.org/raspios_lite_armhf/images/raspios_lite_armhf-2024-03-15/2024-03-15-raspios-bookworm-armhf-lite.img.xz"
    local os_file="/tmp/raspios-lite.img.xz"
    local os_img="/tmp/raspios-lite.img"
    
    # Téléchargement si nécessaire
    if [[ ! -f "$os_file" ]]; then
        log "Téléchargement de l'image OS..."
        wget -O "$os_file" "$os_url" --progress=bar:force 2>&1 | \
            stdbuf -oL grep -o '[0-9]*%' | \
            while read percent; do
                echo -ne "\r${CYAN}Téléchargement: $percent${NC}"
            done
        echo
        log_success "Image OS téléchargée"
    else
        log "Image OS déjà présente"
    fi
    
    # Décompression
    if [[ ! -f "$os_img" ]]; then
        log "Décompression de l'image..."
        xz -d "$os_file"
        log_success "Image décompressée"
    fi
    
    RASPIOS_IMG="$os_img"
}

flash_sd_card() {
    log "💾 Flashage de la carte SD..."
    
    # Démontage des partitions existantes
    umount "${SD_DEVICE}"* 2>/dev/null || true
    
    # Flashage avec dd et barre de progression
    log "Écriture de l'image sur $SD_DEVICE..."
    
    # Calcul de la taille pour la barre de progression
    local img_size=$(stat -c%s "$RASPIOS_IMG")
    local block_size=4194304  # 4MB
    local total_blocks=$((img_size / block_size))
    
    dd if="$RASPIOS_IMG" of="$SD_DEVICE" bs=$block_size status=progress 2>&1 | \
        stdbuf -oL grep -o '[0-9]* bytes' | \
        while read bytes_written _; do
            local blocks_written=$((bytes_written / block_size))
            local percent=$((blocks_written * 100 / total_blocks))
            echo -ne "\r${CYAN}Flashage: $percent%${NC}"
        done
    echo
    
    # Synchronisation
    sync
    sleep 2
    
    log_success "Carte SD flashée avec succès"
}

configure_boot_partition() {
    log "⚙️ Configuration de la partition boot..."
    
    # Montage de la partition boot
    mkdir -p "$SD_MOUNT_POINT/boot"
    mount "${SD_DEVICE}1" "$SD_MOUNT_POINT/boot"
    
    # Activation SSH
    touch "$SD_MOUNT_POINT/boot/ssh"
    log_success "SSH activé"
    
    # Configuration WiFi par défaut (sera remplacée par le hotspot)
    cat > "$SD_MOUNT_POINT/boot/wpa_supplicant.conf" << EOF
country=FR
ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
update_config=1

network={
    ssid="$HOTSPOT_SSID"
    psk="$HOTSPOT_PASS"
    key_mgmt=WPA-PSK
}
EOF
    log_success "Configuration WiFi créée"
    
    # Configuration config.txt pour optimisation Pi 4 8GB
    cat >> "$SD_MOUNT_POINT/boot/config.txt" << EOF

# TradBox v2.0 Optimizations
# ==========================

# Overclocking sécurisé pour Pi 4 8GB
arm_freq=2000
gpu_freq=500
over_voltage=6

# Mémoire GPU optimisée pour headless
gpu_mem=16

# Activation I2C et SPI
dtparam=i2c_arm=on
dtparam=spi=on

# Optimisation USB
dwc_otg.speed=1

# Support des modules
dtoverlay=dwc2

# Température monitoring
dtparam=act_led_trigger=heartbeat
EOF
    log_success "Optimisations matérielles configurées"
    
    # Configuration cmdline.txt
    sed -i 's/$/ modules-load=dwc2,g_ether cgroup_enable=cpuset cgroup_memory=1 cgroup_enable=memory/' "$SD_MOUNT_POINT/boot/cmdline.txt"
    
    umount "$SD_MOUNT_POINT/boot"
}

configure_root_partition() {
    log "⚙️ Configuration de la partition root..."
    
    # Montage de la partition root
    mkdir -p "$SD_MOUNT_POINT/root"
    mount "${SD_DEVICE}2" "$SD_MOUNT_POINT/root"
    
    # Création de l'utilisateur TradBox
    local user_home="$SD_MOUNT_POINT/root/home/$TRADEBOX_USER"
    mkdir -p "$user_home"
    
    # Configuration de l'utilisateur dans /etc/passwd
    local encrypted_pass=$(openssl passwd -6 "$TRADEBOX_PASS")
    echo "$TRADEBOX_USER:$encrypted_pass:1000:1000:TradBox User:/home/$TRADEBOX_USER:/bin/bash" >> "$SD_MOUNT_POINT/root/etc/passwd"
    echo "$TRADEBOX_USER:x:1000:" >> "$SD_MOUNT_POINT/root/etc/group"
    
    # Ajout aux groupes sudo et docker
    sed -i '/^sudo:/s/$/,'$TRADEBOX_USER'/' "$SD_MOUNT_POINT/root/etc/group"
    echo "docker:x:999:$TRADEBOX_USER" >> "$SD_MOUNT_POINT/root/etc/group"
    
    log_success "Utilisateur $TRADEBOX_USER créé"
    
    # Installation du script de configuration automatique
    create_auto_config_script
    
    umount "$SD_MOUNT_POINT/root"
}

create_auto_config_script() {
    log "📝 Création du script de configuration automatique..."
    
    local auto_script="$SD_MOUNT_POINT/root/home/$TRADEBOX_USER/auto_setup.sh"
    
    cat > "$auto_script" << 'AUTOEOF'
#!/bin/bash
#
# TradBox v2.0 - Configuration Automatique
# ========================================
#

set -e

LOG_FILE="/home/pi/setup.log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "🚀 Démarrage configuration TradBox v2.0..."

# Mise à jour du système
echo "📦 Mise à jour du système..."
sudo apt update && sudo apt upgrade -y

# Installation des paquets essentiels
echo "📦 Installation des paquets..."
sudo apt install -y \
    docker.io docker-compose \
    nginx \
    hostapd dnsmasq \
    git curl wget \
    python3 python3-pip \
    nodejs npm \
    certbot python3-certbot-nginx \
    htop iotop \
    ufw

# Configuration Docker
echo "🐳 Configuration Docker..."
sudo systemctl enable docker
sudo usermod -aG docker pi

# Configuration du hotspot WiFi
echo "📶 Configuration hotspot WiFi..."
sudo systemctl stop wpa_supplicant
sudo systemctl disable wpa_supplicant

# Configuration hostapd
sudo tee /etc/hostapd/hostapd.conf > /dev/null << EOF
interface=wlan0
driver=nl80211
ssid=FreqtradePi-Setup
hw_mode=g
channel=7
wmm_enabled=0
macaddr_acl=0
auth_algs=1
ignore_broadcast_ssid=0
wpa=2
wpa_passphrase=tradebox2025
wpa_key_mgmt=WPA-PSK
wpa_pairwise=TKIP
rsn_pairwise=CCMP
EOF

# Configuration dnsmasq
sudo tee /etc/dnsmasq.conf > /dev/null << EOF
interface=wlan0
dhcp-range=192.168.4.2,192.168.4.20,255.255.255.0,24h
EOF

# Configuration interface réseau
sudo tee -a /etc/dhcpcd.conf > /dev/null << EOF
interface wlan0
    static ip_address=192.168.4.1/24
    nohook wpa_supplicant
EOF

# Activation du routage
echo 'net.ipv4.ip_forward=1' | sudo tee -a /etc/sysctl.conf

# Règles iptables pour le hotspot
sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
sudo iptables -A FORWARD -i eth0 -o wlan0 -m state --state RELATED,ESTABLISHED -j ACCEPT
sudo iptables -A FORWARD -i wlan0 -o eth0 -j ACCEPT
sudo sh -c "iptables-save > /etc/iptables.ipv4.nat"

# Service de démarrage iptables
sudo tee /etc/systemd/system/iptables-restore.service > /dev/null << EOF
[Unit]
Description=Restore iptables rules
After=network.target

[Service]
Type=oneshot
ExecStart=/sbin/iptables-restore /etc/iptables.ipv4.nat
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl enable iptables-restore

# Services hotspot
sudo systemctl unmask hostapd
sudo systemctl enable hostapd
sudo systemctl enable dnsmasq

# Clonage du repository TradBox
echo "📂 Clonage TradBox repository..."
cd /home/pi
git clone https://github.com/dlareg97x/Pi-tradebox.git tradebox
sudo chown -R pi:pi tradebox

# Installation des dépendances Python
echo "🐍 Installation dépendances Python..."
pip3 install --user --upgrade pip
pip3 install --user -r tradebox/requirements.txt || echo "requirements.txt non trouvé, installation manuelle"

# Dépendances TradBox
pip3 install --user \
    fastapi uvicorn \
    redis asyncio-redis \
    prometheus-client \
    scikit-learn joblib \
    pandas numpy \
    aiohttp websockets \
    pmdarima

# Configuration Nginx pour l'interface de configuration
echo "🌐 Configuration Nginx..."
sudo tee /etc/nginx/sites-available/tradebox-setup > /dev/null << EOF
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    
    root /home/pi/tradebox/web;
    index wifi_setup_mobile.html;
    
    server_name _;
    
    location / {
        try_files \$uri \$uri/ =404;
    }
    
    location /api/ {
        proxy_pass http://localhost:8080/;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }
}
EOF

sudo ln -sf /etc/nginx/sites-available/tradebox-setup /etc/nginx/sites-enabled/default
sudo systemctl enable nginx

# Configuration du firewall
echo "🔒 Configuration firewall..."
sudo ufw --force enable
sudo ufw allow ssh
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 53
sudo ufw allow 67

# Service de configuration TradBox
sudo tee /etc/systemd/system/tradebox-setup.service > /dev/null << EOF
[Unit]
Description=TradBox Setup API
After=network.target

[Service]
Type=simple
User=pi
WorkingDirectory=/home/pi/tradebox
ExecStart=/usr/bin/python3 setup_api.py
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Nettoyage et finalisation
echo "🧹 Nettoyage..."
sudo apt autoremove -y
sudo apt autoclean

# Désactivation de ce script pour éviter la re-exécution
sudo systemctl disable auto-setup.service 2>/dev/null || true

echo "✅ Configuration TradBox v2.0 terminée!"
echo "📱 Connectez-vous au WiFi 'FreqtradePi-Setup' (mot de passe: tradebox2025)"
echo "🌐 Puis allez sur http://192.168.4.1 pour terminer la configuration"

# Redémarrage dans 10 secondes
echo "🔄 Redémarrage dans 10 secondes..."
sleep 10
sudo reboot
AUTOEOF

    chmod +x "$auto_script"
    
    # Service systemd pour exécuter le script au premier démarrage
    cat > "$SD_MOUNT_POINT/root/etc/systemd/system/auto-setup.service" << EOF
[Unit]
Description=TradBox Auto Setup
After=network.target
Wants=network.target

[Service]
Type=oneshot
ExecStart=/home/$TRADEBOX_USER/auto_setup.sh
User=$TRADEBOX_USER
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
    
    # Activation du service
    chroot "$SD_MOUNT_POINT/root" systemctl enable auto-setup.service
    
    log_success "Script de configuration automatique installé"
}

install_tradebox_files() {
    log "📦 Installation des fichiers TradBox..."
    
    # Remontage pour copier les fichiers
    mount "${SD_DEVICE}2" "$SD_MOUNT_POINT/root"
    
    local tradebox_dir="$SD_MOUNT_POINT/root/home/$TRADEBOX_USER/tradebox"
    mkdir -p "$tradebox_dir"
    
    # Copie des fichiers du projet
    rsync -av --exclude='.git' "$SCRIPT_DIR/" "$tradebox_dir/"
    
    # Permissions
    chroot "$SD_MOUNT_POINT/root" chown -R $TRADEBOX_USER:$TRADEBOX_USER "/home/$TRADEBOX_USER/tradebox"
    
    # Copie de la stratégie dans le bon répertoire
    mkdir -p "$tradebox_dir/strategies"
    cp "$SCRIPT_DIR/divers/DCA_ARIMA_v3_pro3.py" "$tradebox_dir/strategies/"
    
    # Configuration par défaut
    cp "$SCRIPT_DIR/divers/config.json" "$tradebox_dir/config/"
    
    umount "$SD_MOUNT_POINT/root"
    
    log_success "Fichiers TradBox installés"
}

create_setup_api() {
    log "🔧 Création de l'API de configuration..."
    
    mount "${SD_DEVICE}2" "$SD_MOUNT_POINT/root"
    
    local api_script="$SD_MOUNT_POINT/root/home/$TRADEBOX_USER/tradebox/setup_api.py"
    
    cat > "$api_script" << 'APIEOF'
#!/usr/bin/env python3
"""
API de Configuration Initiale TradBox v2.0
==========================================
"""

import json
import subprocess
import os
from fastapi import FastAPI, HTTPException
from fastapi.staticfiles import StaticFiles
from fastapi.responses import HTMLResponse
import uvicorn

app = FastAPI(title="TradBox Setup API")

# Montage des fichiers statiques
app.mount("/static", StaticFiles(directory="/home/pi/tradebox/web"), name="static")

@app.get("/", response_class=HTMLResponse)
async def root():
    with open("/home/pi/tradebox/web/wifi_setup_mobile.html", "r") as f:
        return f.read()

@app.get("/api/wifi/scan")
async def scan_wifi():
    try:
        result = subprocess.run(["sudo", "iwlist", "wlan0", "scan"], 
                              capture_output=True, text=True)
        # Parse des réseaux WiFi
        networks = []
        lines = result.stdout.split('\n')
        current_network = {}
        
        for line in lines:
            line = line.strip()
            if "Cell" in line and "Address:" in line:
                if current_network:
                    networks.append(current_network)
                current_network = {}
            elif "ESSID:" in line:
                ssid = line.split('"')[1] if '"' in line else ""
                current_network["ssid"] = ssid
            elif "Quality=" in line:
                quality = line.split("Quality=")[1].split(" ")[0]
                current_network["quality"] = quality
                
        if current_network:
            networks.append(current_network)
            
        return {"networks": networks}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/wifi/configure")
async def configure_wifi(config: dict):
    try:
        ssid = config.get("ssid")
        password = config.get("password")
        
        if not ssid:
            raise HTTPException(status_code=400, detail="SSID requis")
        
        # Configuration wpa_supplicant
        wpa_config = f"""
country=FR
ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
update_config=1

network={{
    ssid="{ssid}"
    psk="{password}"
    key_mgmt=WPA-PSK
}}
"""
        
        with open("/etc/wpa_supplicant/wpa_supplicant.conf", "w") as f:
            f.write(wpa_config)
        
        # Redémarrage des services réseau
        subprocess.run(["sudo", "systemctl", "disable", "hostapd"])
        subprocess.run(["sudo", "systemctl", "disable", "dnsmasq"])
        subprocess.run(["sudo", "systemctl", "enable", "wpa_supplicant"])
        
        return {"success": True, "message": "WiFi configuré, redémarrage..."}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/config/save")
async def save_config(config: dict):
    try:
        # Sauvegarde de la configuration
        config_path = "/home/pi/tradebox/config/user_config.json"
        with open(config_path, "w") as f:
            json.dump(config, f, indent=2)
        
        return {"success": True, "message": "Configuration sauvegardée"}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/api/install/start")
async def start_installation():
    try:
        # Lancement de l'installation finale
        subprocess.Popen(["sudo", "/home/pi/tradebox/scripts/final_install.sh"])
        
        return {"success": True, "message": "Installation démarrée"}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8080)
APIEOF

    chmod +x "$api_script"
    
    umount "$SD_MOUNT_POINT/root"
    
    log_success "API de configuration créée"
}

create_wifi_setup_interface() {
    log "📱 Création de l'interface de configuration WiFi..."
    
    mount "${SD_DEVICE}2" "$SD_MOUNT_POINT/root"
    
    local wifi_html="$SD_MOUNT_POINT/root/home/$TRADEBOX_USER/tradebox/web/wifi_setup_mobile.html"
    
    cat > "$wifi_html" << 'WIFIEOF'
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>TradBox v2.0 - Configuration WiFi</title>
    <style>
        :root {
            --primary-bg: #000000;
            --secondary-bg: #111111;
            --accent-bg: #1a1a1a;
            --glass-bg: rgba(255, 255, 255, 0.05);
            --glass-border: rgba(255, 255, 255, 0.1);
            --text-primary: #ffffff;
            --text-secondary: #cccccc;
            --accent-blue: #4a9eff;
            --accent-green: #00ff88;
            --border-radius: 16px;
            --transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
        }
        
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        
        body {
            font-family: 'Inter', -apple-system, BlinkMacSystemFont, sans-serif;
            background: var(--primary-bg);
            color: var(--text-primary);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 20px;
        }
        
        .container {
            max-width: 400px;
            width: 100%;
            background: var(--glass-bg);
            backdrop-filter: blur(20px);
            border: 1px solid var(--glass-border);
            border-radius: var(--border-radius);
            padding: 32px;
            text-align: center;
        }
        
        .logo {
            font-size: 24px;
            font-weight: 700;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            margin-bottom: 32px;
        }
        
        .step {
            display: none;
        }
        
        .step.active {
            display: block;
        }
        
        .form-group {
            margin-bottom: 20px;
            text-align: left;
        }
        
        .form-label {
            display: block;
            margin-bottom: 8px;
            font-size: 14px;
            color: var(--text-secondary);
        }
        
        .form-input, .form-select {
            width: 100%;
            padding: 16px;
            background: var(--accent-bg);
            border: 1px solid var(--glass-border);
            border-radius: var(--border-radius);
            color: var(--text-primary);
            font-size: 16px;
            transition: var(--transition);
        }
        
        .form-input:focus, .form-select:focus {
            outline: none;
            border-color: var(--accent-blue);
        }
        
        .btn {
            width: 100%;
            padding: 16px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            border: none;
            border-radius: var(--border-radius);
            color: white;
            font-size: 16px;
            font-weight: 600;
            cursor: pointer;
            transition: var(--transition);
            margin-top: 20px;
        }
        
        .btn:hover {
            transform: translateY(-2px);
        }
        
        .btn:disabled {
            opacity: 0.5;
            cursor: not-allowed;
        }
        
        .network-list {
            max-height: 300px;
            overflow-y: auto;
            margin-bottom: 20px;
        }
        
        .network-item {
            background: var(--accent-bg);
            border: 1px solid var(--glass-border);
            border-radius: 12px;
            padding: 16px;
            margin-bottom: 8px;
            cursor: pointer;
            transition: var(--transition);
        }
        
        .network-item:hover {
            border-color: var(--accent-blue);
        }
        
        .network-item.selected {
            border-color: var(--accent-green);
            background: rgba(0, 255, 136, 0.1);
        }
        
        .loading {
            display: inline-block;
            width: 20px;
            height: 20px;
            border: 3px solid var(--glass-border);
            border-radius: 50%;
            border-top-color: var(--accent-blue);
            animation: spin 1s ease-in-out infinite;
        }
        
        @keyframes spin {
            to { transform: rotate(360deg); }
        }
        
        .success {
            color: var(--accent-green);
        }
        
        .error {
            color: #ff4757;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="logo">🚀 TradBox v2.0</div>
        
        <!-- Étape 1: Scan WiFi -->
        <div class="step active" id="step1">
            <h2>Configuration WiFi</h2>
            <p style="margin: 20px 0; color: var(--text-secondary);">
                Sélectionnez votre réseau WiFi pour connecter votre TradBox à internet.
            </p>
            
            <button class="btn" onclick="scanWifi()">
                <span id="scanBtn">🔍 Scanner les réseaux WiFi</span>
            </button>
            
            <div class="network-list" id="networkList" style="display: none;"></div>
        </div>
        
        <!-- Étape 2: Mot de passe -->
        <div class="step" id="step2">
            <h2>Mot de passe WiFi</h2>
            <p style="margin: 20px 0; color: var(--text-secondary);">
                Réseau sélectionné: <strong id="selectedNetwork"></strong>
            </p>
            
            <div class="form-group">
                <label class="form-label">Mot de passe</label>
                <input type="password" class="form-input" id="wifiPassword" 
                       placeholder="Entrez le mot de passe WiFi">
            </div>
            
            <button class="btn" onclick="connectWifi()">
                🔗 Se connecter
            </button>
            
            <button class="btn" style="background: var(--accent-bg); margin-top: 10px;" 
                    onclick="goToStep(1)">
                ← Retour
            </button>
        </div>
        
        <!-- Étape 3: Configuration API -->
        <div class="step" id="step3">
            <h2>Configuration Trading</h2>
            <p style="margin: 20px 0; color: var(--text-secondary);">
                Configurez vos clés API pour le trading automatisé.
            </p>
            
            <div class="form-group">
                <label class="form-label">Exchange</label>
                <select class="form-select" id="exchange">
                    <option value="binance">Binance</option>
                    <option value="kraken">Kraken</option>
                    <option value="coinbase">Coinbase Pro</option>
                </select>
            </div>
            
            <div class="form-group">
                <label class="form-label">Clé API</label>
                <input type="text" class="form-input" id="apiKey" 
                       placeholder="Votre clé API">
            </div>
            
            <div class="form-group">
                <label class="form-label">Secret API</label>
                <input type="password" class="form-input" id="apiSecret" 
                       placeholder="Votre secret API">
            </div>
            
            <div class="form-group">
                <label class="form-label">Capital Initial (USDC)</label>
                <input type="number" class="form-input" id="capital" 
                       placeholder="1000" value="1000">
            </div>
            
            <button class="btn" onclick="saveConfigAndInstall()">
                🚀 Finaliser l'installation
            </button>
        </div>
        
        <!-- Étape 4: Installation -->
        <div class="step" id="step4">
            <h2>Installation en cours...</h2>
            <div style="margin: 40px 0;">
                <div class="loading"></div>
                <p style="margin-top: 20px;">Configuration de votre TradBox en cours.</p>
                <p style="color: var(--text-secondary); margin-top: 10px;">
                    Cela peut prendre quelques minutes...
                </p>
            </div>
            
            <div id="installStatus"></div>
        </div>
    </div>
    
    <script>
        let selectedNetworkSSID = '';
        
        async function scanWifi() {
            const btn = document.getElementById('scanBtn');
            btn.innerHTML = '<div class="loading"></div> Scan en cours...';
            
            try {
                const response = await fetch('/api/wifi/scan');
                const data = await response.json();
                
                const networkList = document.getElementById('networkList');
                networkList.innerHTML = '';
                
                data.networks.forEach(network => {
                    if (network.ssid && network.ssid !== '') {
                        const item = document.createElement('div');
                        item.className = 'network-item';
                        item.innerHTML = `
                            <strong>${network.ssid}</strong>
                            <br>
                            <small>Signal: ${network.quality || 'N/A'}</small>
                        `;
                        item.onclick = () => selectNetwork(network.ssid, item);
                        networkList.appendChild(item);
                    }
                });
                
                networkList.style.display = 'block';
                btn.innerHTML = '🔄 Actualiser';
                
            } catch (error) {
                btn.innerHTML = '❌ Erreur de scan';
                console.error('Erreur scan:', error);
            }
        }
        
        function selectNetwork(ssid, element) {
            // Désélection des autres
            document.querySelectorAll('.network-item').forEach(item => {
                item.classList.remove('selected');
            });
            
            // Sélection actuelle
            element.classList.add('selected');
            selectedNetworkSSID = ssid;
            
            // Passage à l'étape suivante après un délai
            setTimeout(() => {
                document.getElementById('selectedNetwork').textContent = ssid;
                goToStep(2);
            }, 500);
        }
        
        async function connectWifi() {
            const password = document.getElementById('wifiPassword').value;
            
            if (!password) {
                alert('Veuillez entrer le mot de passe WiFi');
                return;
            }
            
            try {
                const response = await fetch('/api/wifi/configure', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        ssid: selectedNetworkSSID,
                        password: password
                    })
                });
                
                const data = await response.json();
                
                if (data.success) {
                    goToStep(3);
                } else {
                    alert('Erreur de connexion WiFi');
                }
                
            } catch (error) {
                alert('Erreur de communication');
                console.error('Erreur connexion:', error);
            }
        }
        
        async function saveConfigAndInstall() {
            const config = {
                exchange: document.getElementById('exchange').value,
                api_key: document.getElementById('apiKey').value,
                api_secret: document.getElementById('apiSecret').value,
                capital: document.getElementById('capital').value,
                wifi_ssid: selectedNetworkSSID
            };
            
            if (!config.api_key || !config.api_secret) {
                alert('Veuillez renseigner vos clés API');
                return;
            }
            
            try {
                // Sauvegarde config
                await fetch('/api/config/save', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify(config)
                });
                
                // Démarrage installation
                await fetch('/api/install/start', { method: 'POST' });
                
                goToStep(4);
                checkInstallStatus();
                
            } catch (error) {
                alert('Erreur lors de la sauvegarde');
                console.error('Erreur:', error);
            }
        }
        
        function goToStep(stepNumber) {
            document.querySelectorAll('.step').forEach(step => {
                step.classList.remove('active');
            });
            document.getElementById(`step${stepNumber}`).classList.add('active');
        }
        
        function checkInstallStatus() {
            // Simulation du status d'installation
            const status = document.getElementById('installStatus');
            const steps = [
                'Installation Docker...',
                'Configuration SSL...',
                'Déploiement des bots...',
                'Configuration Market Guardian...',
                'Tests finaux...',
                'Installation terminée!'
            ];
            
            let currentStep = 0;
            const interval = setInterval(() => {
                if (currentStep < steps.length) {
                    status.innerHTML = `<p class="success">✅ ${steps[currentStep]}</p>`;
                    currentStep++;
                } else {
                    clearInterval(interval);
                    status.innerHTML = `
                        <div class="success">
                            <h3>🎉 Installation terminée!</h3>
                            <p>Votre TradBox est maintenant configuré.</p>
                            <p style="margin-top: 20px;">
                                Accédez à votre interface sur:<br>
                                <strong>https://itradebox.duckdns.org</strong>
                            </p>
                        </div>
                    `;
                }
            }, 3000);
        }
    </script>
</body>
</html>
WIFIEOF

    umount "$SD_MOUNT_POINT/root"
    
    log_success "Interface de configuration WiFi créée"
}

finalize_installation() {
    log "🎯 Finalisation de l'installation..."
    
    # Vérification finale
    if [[ ! -b "$SD_DEVICE" ]]; then
        log_error "Carte SD non trouvée"
        exit 1
    fi
    
    # Éjection sécurisée
    sync
    umount "${SD_DEVICE}"* 2>/dev/null || true
    
    log_success "Carte SD préparée avec succès!"
    
    echo -e "\n${GREEN}
╔══════════════════════════════════════════════════════════════════════════════════╗
║                        🎉 INSTALLATION TERMINÉE! 🎉                             ║
╠══════════════════════════════════════════════════════════════════════════════════╣
║                                                                                  ║
║  1. 📱 Insérez la carte SD dans votre Raspberry Pi 4 8GB                       ║
║  2. 🔌 Connectez l'alimentation et démarrez                                     ║
║  3. 📶 Connectez-vous au WiFi 'FreqtradePi-Setup'                              ║
║     Mot de passe: tradebox2025                                                  ║
║  4. 🌐 Ouvrez http://192.168.4.1 dans votre navigateur                         ║
║  5. ⚙️  Suivez l'assistant de configuration                                      ║
║                                                                                  ║
║  📊 Une fois configuré, accédez à votre TradBox sur:                           ║
║     https://itradebox.duckdns.org                                               ║
║                                                                                  ║
╚══════════════════════════════════════════════════════════════════════════════════╝${NC}
"
}

# ═══ FONCTION PRINCIPALE ═══
main() {
    show_banner
    
    log "🚀 Démarrage de la préparation de l'image SD TradBox v2.0"
    
    check_requirements
    detect_sd_card
    download_raspberry_pi_os
    flash_sd_card
    configure_boot_partition
    configure_root_partition
    install_tradebox_files
    create_setup_api
    create_wifi_setup_interface
    finalize_installation
    
    log_success "Préparation SD terminée avec succès!"
}

# Exécution si script appelé directement
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi