# 📋 TradBox v2.0 - Guide Administrateur

Guide complet d'installation, configuration et maintenance pour administrateurs système.

## 🎯 Prérequis Administrateur

### 💻 Matériel Requis
- **Raspberry Pi 4 8GB RAM** (modèle B)
- **Carte SD 64GB minimum** (128GB recommandé, Classe 10+)
- **Alimentation officielle** 15.3W (5.1V/3A)
- **Câble Ethernet** (pour installation initiale)
- **Ventilateur/dissipateur** (fortement recommandé)

### 🌐 Prérequis Réseau
- **Connexion internet stable** (≥ 10 Mbps)
- **Port 80/443 ouvert** (redirection NAT)
- **Accès routeur** pour configuration ports
- **IP publique fixe** ou dynamique

### 🔧 Outils Nécessaires
- **Lecteur de carte SD** USB
- **Ordinateur Linux/Windows/macOS** pour préparation
- **Terminal SSH** (PuTTY, Terminal, etc.)
- **Navigateur web moderne** pour interface

## 🚀 Installation Complète

### Étape 1: Préparation Image SD

```bash
# 1. Cloner le repository
git clone https://github.com/dlareg97x/Pi-tradebox.git
cd Pi-tradebox

# 2. Rendre le script exécutable
chmod +x scripts/prepare_sd_image.sh

# 3. Exécuter en tant que root
sudo ./scripts/prepare_sd_image.sh
```

**Le script automatise:**
- ✅ Téléchargement Raspberry Pi OS Lite
- ✅ Flash sur carte SD sélectionnée
- ✅ Configuration SSH et WiFi hotspot
- ✅ Installation scripts auto-config
- ✅ Optimisations Raspberry Pi 4 8GB

### Étape 2: Premier Démarrage

```bash
# 1. Insérer la carte SD dans le Raspberry Pi
# 2. Connecter alimentation (LED rouge = power, LED verte = activité)
# 3. Attendre 2-3 minutes pour le boot complet
# 4. Le hotspot WiFi "FreqtradePi-Setup" devient disponible
```

**Timeline attendue:**
- 0-30s: Boot initial
- 30s-2min: Configuration automatique
- 2-3min: Hotspot WiFi actif
- 3-5min: Services complètement opérationnels

### Étape 3: Configuration Initiale

```bash
# 1. Se connecter au WiFi "FreqtradePi-Setup"
# Mot de passe: tradebox2025

# 2. Ouvrir navigateur sur http://192.168.4.1
# 3. Suivre l'assistant de configuration:
#    - Sélection réseau WiFi principal
#    - Configuration clés API exchange
#    - Paramètres de trading initiaux
#    - Validation et déploiement final
```

### Étape 4: Finalisation Automatique

Le système finalise automatiquement:
- ✅ Connexion au WiFi principal
- ✅ Configuration DuckDNS + SSL
- ✅ Déploiement stack Docker complète
- ✅ Test de tous les services
- ✅ Activation monitoring

## 🔧 Configuration Avancée

### Configuration DuckDNS Manuel

Si l'automatisation échoue:

```bash
# Connexion SSH au Pi
ssh pi@192.168.4.1  # Ou IP locale
# Mot de passe: TradBox2025!

# Configuration manuelle DuckDNS
sudo ./scripts/setup_duckdns.sh

# Vérification status
sudo systemctl status duckdns
curl -s https://itradebox.duckdns.org/health
```

### Configuration Exchange APIs

Modification des clés API après installation:

```bash
# Édition des configurations bots
sudo nano /opt/tradebox/config/config_bot1.json
sudo nano /opt/tradebox/config/config_bot2.json
sudo nano /opt/tradebox/config/config_bot3.json

# Dans chaque fichier, modifier:
{
  "exchange": {
    "name": "binance",
    "key": "VOTRE_CLE_API",
    "secret": "VOTRE_SECRET_API"
  }
}

# Redémarrage des services
docker stack rm tradebox
sleep 10
docker stack deploy -c docker-compose-final.yml tradebox
```

### Optimisation Performance

Configuration pour Raspberry Pi 4 8GB:

```bash
# Configuration mémoire (dans /boot/config.txt)
gpu_mem=16                    # Mémoire GPU minimale
arm_freq=2000                 # Overclocking CPU sécurisé
over_voltage=6                # Voltage pour overclocking

# Configuration SWAP (SSD externe recommandé)
sudo dphys-swapfile swapoff
sudo nano /etc/dphys-swapfile
# CONF_SWAPSIZE=4096
sudo dphys-swapfile setup
sudo dphys-swapfile swapon

# Vérification performance
vcgencmd measure_temp         # Température CPU
vcgencmd get_throttled        # Status throttling
htop                         # Utilisation ressources
```

## 📊 Monitoring et Maintenance

### Surveillance Système

```bash
# Status global des services
docker stack ps tradebox

# Logs en temps réel
docker service logs -f tradebox_market_guardian
docker service logs -f tradebox_freqtrade_bot1

# Métriques système
curl -s http://localhost:9090/api/v1/query?query=up
curl -s http://localhost:3000/api/health

# Status DuckDNS
tail -f /opt/tradebox/duckdns/duck.log
```

### Dashboard Grafana

Configuration accès administrateur:

```bash
# Accès: https://itradebox.duckdns.org/grafana
# Login initial:
# User: admin
# Password: TradBox2025!

# Changement mot de passe
docker exec -it tradebox_grafana grafana-cli admin reset-admin-password NOUVEAU_MOT_DE_PASSE
```

### Maintenance Quotidienne

Script de maintenance automatisé:

```bash
# Créer script de maintenance
sudo nano /opt/tradebox/scripts/daily_maintenance.sh
```

```bash
#!/bin/bash
# Maintenance quotidienne TradBox

LOG_FILE="/var/log/tradebox_maintenance.log"
DATE=$(date '+%Y-%m-%d %H:%M:%S')

echo "[$DATE] Début maintenance quotidienne" >> $LOG_FILE

# Nettoyage logs anciens
find /opt/tradebox/logs -name "*.log" -mtime +7 -delete
find /var/log -name "*tradebox*" -mtime +14 -delete

# Nettoyage Docker
docker system prune -f --volumes

# Vérification espace disque
DISK_USAGE=$(df / | awk 'NR==2{print $5}' | cut -d'%' -f1)
if [ $DISK_USAGE -gt 80 ]; then
    echo "[$DATE] ATTENTION: Espace disque faible ($DISK_USAGE%)" >> $LOG_FILE
fi

# Vérification température
TEMP=$(vcgencmd measure_temp | cut -d'=' -f2 | cut -d'°' -f1)
if (( $(echo "$TEMP > 70" | bc -l) )); then
    echo "[$DATE] ATTENTION: Température élevée ($TEMP°C)" >> $LOG_FILE
fi

# Backup configuration
tar -czf /opt/tradebox/backups/config_$(date +%Y%m%d).tar.gz /opt/tradebox/config/

# Test connectivité services
curl -sf https://itradebox.duckdns.org/health || echo "[$DATE] ERREUR: Service principal inaccessible" >> $LOG_FILE

echo "[$DATE] Maintenance terminée" >> $LOG_FILE
```

```bash
# Rendre exécutable et programmer
chmod +x /opt/tradebox/scripts/daily_maintenance.sh
(crontab -l; echo "0 2 * * * /opt/tradebox/scripts/daily_maintenance.sh") | crontab -
```

## 🚨 Résolution de Problèmes

### Problèmes Communs

#### 1. Raspberry Pi ne démarre pas
```bash
# Vérifications:
- LED rouge allumée? (alimentation)
- LED verte clignote? (activité SD)
- Carte SD bien insérée?
- Alimentation 5.1V/3A minimum?

# Solutions:
- Re-flasher la carte SD
- Tester autre carte SD
- Vérifier alimentation
```

#### 2. Hotspot WiFi absent
```bash
# Diagnostic SSH (si ethernet disponible)
ssh pi@IP_RASPBERRY

# Vérification services
sudo systemctl status hostapd
sudo systemctl status dnsmasq

# Redémarrage services hotspot
sudo systemctl restart hostapd
sudo systemctl restart dnsmasq
```

#### 3. DuckDNS ne fonctionne pas
```bash
# Test manuel
curl "https://www.duckdns.org/update?domains=itradebox&token=b7158ecb-a853-4713-a0d9-4a1196be6c7f&ip=IP_PUBLIQUE"

# Vérification logs
tail -f /opt/tradebox/duckdns/duck.log

# Test résolution DNS
nslookup itradebox.duckdns.org 8.8.8.8
```

#### 4. Services Docker ne démarrent pas
```bash
# Status des services
docker stack ps tradebox
docker service ls

# Logs détaillés
docker service logs tradebox_market_guardian

# Redémarrage complet
docker stack rm tradebox
sleep 30
docker stack deploy -c docker-compose-final.yml tradebox
```

#### 5. Interface inaccessible
```bash
# Vérification Nginx
sudo systemctl status nginx
sudo nginx -t

# Vérification certificat SSL
openssl s_client -connect itradebox.duckdns.org:443

# Logs Nginx
tail -f /var/log/nginx/error.log
```

### Récupération d'Urgence

#### Accès SSH d'urgence
```bash
# Si interface web inaccessible, connexion directe:
ssh pi@IP_LOCALE_RASPBERRY
# Mot de passe: TradBox2025!

# Diagnostic complet
sudo /opt/tradebox/scripts/diagnostic.sh
```

#### Reset Factory
```bash
# Sauvegarde données importantes
sudo tar -czf /tmp/tradebox_backup.tar.gz /opt/tradebox/config /opt/tradebox/data

# Reset configuration
sudo rm -rf /opt/tradebox/config/*
sudo cp /opt/tradebox/config_default/* /opt/tradebox/config/

# Redéploiement
docker stack rm tradebox
docker stack deploy -c docker-compose-final.yml tradebox
```

## 🔐 Sécurité Avancée

### Durcissement Système

```bash
# Mise à jour sécurité automatique
sudo apt install unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades

# Configuration SSH sécurisée
sudo nano /etc/ssh/sshd_config
# PasswordAuthentication no (après configuration clés)
# PermitRootLogin no
# Port 2222 (port non-standard)

# Fail2Ban pour protection brute-force
sudo apt install fail2ban
sudo systemctl enable fail2ban
```

### Monitoring Sécurité

```bash
# Monitoring intrusions
sudo apt install lynis
sudo lynis audit system

# Scan des ports ouverts
nmap -sS -O localhost

# Vérification intégrité
sudo aide --init
sudo aide --check
```

### Backup et Récupération

```bash
# Script backup complet
sudo nano /opt/tradebox/scripts/backup.sh
```

```bash
#!/bin/bash
BACKUP_DIR="/opt/tradebox/backups"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="tradebox_backup_$DATE.tar.gz"

# Création répertoire backup
mkdir -p $BACKUP_DIR

# Backup configuration et données
tar -czf $BACKUP_DIR/$BACKUP_FILE \
    /opt/tradebox/config \
    /opt/tradebox/data \
    /opt/tradebox/logs \
    /etc/nginx/sites-available/tradebox-ssl

# Backup base de données (si applicable)
# docker exec tradebox_redis redis-cli BGSAVE

# Nettoyage anciens backups (garder 30 jours)
find $BACKUP_DIR -name "tradebox_backup_*.tar.gz" -mtime +30 -delete

echo "Backup créé: $BACKUP_FILE"
```

## 📞 Support Technique

### Collecte d'Informations

Pour le support, collecter:

```bash
# Informations système
/opt/tradebox/scripts/collect_info.sh > system_info.txt
```

```bash
#!/bin/bash
# Script de collecte d'informations diagnostic

echo "=== INFORMATIONS SYSTÈME ==="
uname -a
cat /etc/os-release
vcgencmd version

echo -e "\n=== MATÉRIEL ==="
vcgencmd get_mem arm
vcgencmd get_mem gpu
vcgencmd measure_temp
vcgencmd get_throttled

echo -e "\n=== RÉSEAU ==="
ip addr show
curl -s https://api.ipify.org
nslookup itradebox.duckdns.org

echo -e "\n=== DOCKER ==="
docker version
docker stack ps tradebox

echo -e "\n=== SERVICES ==="
systemctl status nginx
systemctl status docker

echo -e "\n=== RESSOURCES ==="
free -h
df -h
```

### Contacts Support

- **GitHub Issues**: [Reporter un problème](https://github.com/dlareg97x/Pi-tradebox/issues)
- **Documentation**: [Wiki du projet](https://github.com/dlareg97x/Pi-tradebox/wiki)
- **Communauté**: [Discussions GitHub](https://github.com/dlareg97x/Pi-tradebox/discussions)

---

## 📋 Checklist Post-Installation

- [ ] ✅ Raspberry Pi démarre correctement
- [ ] ✅ Hotspot WiFi fonctionnel
- [ ] ✅ Configuration initiale complétée
- [ ] ✅ DuckDNS résout correctement
- [ ] ✅ Certificat SSL valide
- [ ] ✅ Interface accessible via HTTPS
- [ ] ✅ 6 bots visibles dans l'interface
- [ ] ✅ Market Guardian actif
- [ ] ✅ Grafana accessible
- [ ] ✅ Prometheus collecte métriques
- [ ] ✅ Clés API configurées
- [ ] ✅ Tests trading réussis
- [ ] ✅ Backup automatique programmé
- [ ] ✅ Monitoring alertes configuré

**🎉 Installation réussie! Votre TradBox v2.0 est opérationnel.**