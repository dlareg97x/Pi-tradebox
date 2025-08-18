#!/bin/bash
#
# TradBox v2.0 - Configuration DuckDNS et SSL
# ============================================
#
# Configuration automatique du DNS dynamique et certificats SSL
# pour l'accès distant sécurisé
#
# Auteur: dlareg97x
# Version: 2.0 Enterprise Grade
# Date: 2025-01-XX
#

set -e

# ═══ VARIABLES GLOBALES ═══
DUCKDNS_DOMAIN="itradebox.duckdns.org"
DUCKDNS_TOKEN="b7158ecb-a853-4713-a0d9-4a1196be6c7f"
DUCKDNS_DIR="/opt/tradebox/duckdns"
CERTBOT_DIR="/etc/letsencrypt"
LOG_FILE="/var/log/tradebox_duckdns.log"

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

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
║                    🌐 TRADBOX v2.0 - CONFIGURATION DUCKDNS 🌐                   ║
║                          Configuration DNS Dynamique + SSL                       ║
╠══════════════════════════════════════════════════════════════════════════════════╣
║  🔗 Domaine: $DUCKDNS_DOMAIN                                    ║
║  🔒 SSL/HTTPS automatique avec Let's Encrypt                                    ║
║  🔄 Mise à jour IP automatique toutes les 5 minutes                             ║
║  📱 Accès distant sécurisé pour interface mobile                                ║
╚══════════════════════════════════════════════════════════════════════════════════╝${NC}
"
}

check_requirements() {
    log "🔍 Vérification des prérequis..."
    
    # Vérification root
    if [[ $EUID -ne 0 ]]; then
        log_error "Ce script doit être exécuté en tant que root"
        exit 1
    fi
    
    # Vérification des outils
    local tools=("curl" "wget" "crontab" "certbot")
    for tool in "${tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            log_warning "Installation de $tool..."
            apt update && apt install -y "$tool"
        fi
    done
    
    # Vérification connexion internet
    if ! curl -s --max-time 5 https://www.duckdns.org > /dev/null; then
        log_error "Connexion internet requise"
        exit 1
    fi
    
    log_success "Prérequis validés"
}

get_public_ip() {
    log "🌐 Détection de l'adresse IP publique..."
    
    # Essai de plusieurs services pour la fiabilité
    local ip_services=(
        "https://ipv4.icanhazip.com"
        "https://api.ipify.org"
        "https://checkip.amazonaws.com"
        "https://ifconfig.me/ip"
    )
    
    for service in "${ip_services[@]}"; do
        local public_ip=$(curl -s --max-time 5 "$service" 2>/dev/null | tr -d '\n\r ')
        
        if [[ "$public_ip" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
            echo "$public_ip"
            log_success "IP publique détectée: $public_ip"
            return 0
        fi
    done
    
    log_error "Impossible de détecter l'IP publique"
    return 1
}

test_duckdns_token() {
    log "🔑 Test du token DuckDNS..."
    
    local public_ip=$(get_public_ip)
    if [[ -z "$public_ip" ]]; then
        return 1
    fi
    
    # Test de mise à jour DuckDNS
    local response=$(curl -s "https://www.duckdns.org/update?domains=${DUCKDNS_DOMAIN}&token=${DUCKDNS_TOKEN}&ip=${public_ip}")
    
    if [[ "$response" == "OK" ]]; then
        log_success "Token DuckDNS valide"
        return 0
    else
        log_error "Token DuckDNS invalide ou erreur de mise à jour"
        return 1
    fi
}

setup_duckdns_directory() {
    log "📁 Création de l'environnement DuckDNS..."
    
    # Création du répertoire
    mkdir -p "$DUCKDNS_DIR"
    cd "$DUCKDNS_DIR"
    
    # Script de mise à jour DuckDNS
    cat > "$DUCKDNS_DIR/duck.sh" << EOF
#!/bin/bash
#
# Script de mise à jour DuckDNS automatique
# =========================================
#

DOMAIN="$DUCKDNS_DOMAIN"
TOKEN="$DUCKDNS_TOKEN"
LOG_FILE="$DUCKDNS_DIR/duck.log"

# Fonction de log avec timestamp
log_msg() {
    echo "\$(date '+%Y-%m-%d %H:%M:%S') - \$1" >> "\$LOG_FILE"
}

# Rotation des logs (garder seulement les 1000 dernières lignes)
if [[ -f "\$LOG_FILE" ]] && [[ \$(wc -l < "\$LOG_FILE") -gt 1000 ]]; then
    tail -n 500 "\$LOG_FILE" > "\$LOG_FILE.tmp"
    mv "\$LOG_FILE.tmp" "\$LOG_FILE"
fi

# Détection IP publique
get_public_ip() {
    local ip_services=(
        "https://ipv4.icanhazip.com"
        "https://api.ipify.org"
        "https://checkip.amazonaws.com"
    )
    
    for service in "\${ip_services[@]}"; do
        local ip=\$(curl -s --max-time 5 "\$service" 2>/dev/null | tr -d '\\n\\r ')
        if [[ "\$ip" =~ ^[0-9]{1,3}\\.[0-9]{1,3}\\.[0-9]{1,3}\\.[0-9]{1,3}\$ ]]; then
            echo "\$ip"
            return 0
        fi
    done
    return 1
}

# IP actuelle du domaine
get_domain_ip() {
    nslookup "\$DOMAIN" 8.8.8.8 2>/dev/null | awk '/^Address: / { print \$2 }' | tail -n1
}

# Mise à jour si nécessaire
public_ip=\$(get_public_ip)
if [[ -z "\$public_ip" ]]; then
    log_msg "ERREUR: Impossible de détecter l'IP publique"
    exit 1
fi

domain_ip=\$(get_domain_ip)
current_ip_file="$DUCKDNS_DIR/current_ip.txt"

# Vérification si l'IP a changé
if [[ -f "\$current_ip_file" ]]; then
    last_ip=\$(cat "\$current_ip_file")
else
    last_ip=""
fi

if [[ "\$public_ip" != "\$last_ip" ]] || [[ "\$public_ip" != "\$domain_ip" ]]; then
    log_msg "Mise à jour IP: \$last_ip -> \$public_ip"
    
    # Mise à jour DuckDNS
    response=\$(curl -s "https://www.duckdns.org/update?domains=\$DOMAIN&token=\$TOKEN&ip=\$public_ip")
    
    if [[ "\$response" == "OK" ]]; then
        echo "\$public_ip" > "\$current_ip_file"
        log_msg "SUCCESS: IP mise à jour avec succès (\$public_ip)"
        
        # Notification optionnelle via webhook
        if [[ -n "\$WEBHOOK_URL" ]]; then
            curl -s -X POST "\$WEBHOOK_URL" \\
                -H "Content-Type: application/json" \\
                -d "{\"type\":\"duckdns_update\",\"domain\":\"\$DOMAIN\",\"ip\":\"\$public_ip\"}" \\
                > /dev/null 2>&1
        fi
    else
        log_msg "ERREUR: Échec mise à jour DuckDNS (\$response)"
        exit 1
    fi
else
    log_msg "INFO: IP inchangée (\$public_ip)"
fi

# Vérification de la résolution DNS
sleep 5
new_domain_ip=\$(get_domain_ip)
if [[ "\$new_domain_ip" == "\$public_ip" ]]; then
    log_msg "SUCCESS: DNS résolu correctement"
else
    log_msg "WARNING: DNS pas encore propagé (\$new_domain_ip vs \$public_ip)"
fi
EOF

    chmod +x "$DUCKDNS_DIR/duck.sh"
    
    log_success "Script DuckDNS créé"
}

setup_cron_job() {
    log "⏰ Configuration de la tâche cron..."
    
    # Suppression des anciennes tâches DuckDNS
    crontab -l 2>/dev/null | grep -v "duck.sh" | crontab -
    
    # Ajout de la nouvelle tâche (toutes les 5 minutes)
    (crontab -l 2>/dev/null; echo "*/5 * * * * $DUCKDNS_DIR/duck.sh") | crontab -
    
    # Vérification que cron est activé
    systemctl enable cron
    systemctl start cron
    
    log_success "Tâche cron configurée (mise à jour toutes les 5 minutes)"
}

install_ssl_certificate() {
    log "🔒 Installation du certificat SSL Let's Encrypt..."
    
    # Installation de certbot si nécessaire
    if ! command -v certbot &> /dev/null; then
        log "Installation de certbot..."
        apt update
        apt install -y certbot python3-certbot-nginx
    fi
    
    # Vérification que le domaine pointe vers cette machine
    log "Vérification de la résolution DNS..."
    sleep 10  # Attente propagation DNS
    
    local domain_ip=$(nslookup "$DUCKDNS_DOMAIN" 8.8.8.8 | awk '/^Address: / { print $2 }' | tail -n1)
    local public_ip=$(get_public_ip)
    
    if [[ "$domain_ip" != "$public_ip" ]]; then
        log_warning "DNS pas encore propagé ($domain_ip vs $public_ip)"
        log "Attente de la propagation DNS (60 secondes)..."
        sleep 60
    fi
    
    # Arrêt temporaire de nginx pour libérer le port 80
    systemctl stop nginx 2>/dev/null || true
    
    # Demande du certificat
    log "Demande du certificat SSL..."
    if certbot certonly \
        --standalone \
        --non-interactive \
        --agree-tos \
        --email "admin@${DUCKDNS_DOMAIN}" \
        --domains "$DUCKDNS_DOMAIN" \
        --rsa-key-size 4096; then
        
        log_success "Certificat SSL obtenu avec succès"
        
        # Configuration du renouvellement automatique
        setup_ssl_renewal
        
    else
        log_error "Échec de l'obtention du certificat SSL"
        return 1
    fi
    
    # Redémarrage de nginx avec la nouvelle configuration
    systemctl start nginx
}

setup_ssl_renewal() {
    log "🔄 Configuration du renouvellement automatique SSL..."
    
    # Script de renouvellement personnalisé
    cat > "/etc/cron.d/certbot-tradebox" << EOF
# Renouvellement automatique certificat TradBox
0 2 * * * root certbot renew --quiet --pre-hook "systemctl stop nginx" --post-hook "systemctl start nginx"
EOF
    
    # Test du renouvellement
    log "Test du renouvellement..."
    if certbot renew --dry-run --quiet; then
        log_success "Renouvellement automatique configuré"
    else
        log_warning "Problème avec le renouvellement automatique"
    fi
}

configure_nginx_ssl() {
    log "🌐 Configuration Nginx avec SSL..."
    
    # Sauvegarde de la configuration existante
    cp /etc/nginx/sites-available/default /etc/nginx/sites-available/default.bak 2>/dev/null || true
    
    # Configuration Nginx avec SSL
    cat > "/etc/nginx/sites-available/tradebox-ssl" << EOF
# TradBox v2.0 - Configuration Nginx avec SSL
# ===========================================

# Redirection HTTP vers HTTPS
server {
    listen 80;
    listen [::]:80;
    server_name $DUCKDNS_DOMAIN;
    
    # Acme challenge pour Let's Encrypt
    location /.well-known/acme-challenge/ {
        root /var/www/html;
        allow all;
    }
    
    # Redirection HTTPS
    location / {
        return 301 https://\$server_name\$request_uri;
    }
}

# Configuration HTTPS principale
server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name $DUCKDNS_DOMAIN;
    
    # Certificats SSL
    ssl_certificate /etc/letsencrypt/live/$DUCKDNS_DOMAIN/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/$DUCKDNS_DOMAIN/privkey.pem;
    
    # Configuration SSL sécurisée
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-RSA-AES128-GCM-SHA256:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-RSA-CHACHA20-POLY1305;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 1d;
    ssl_session_tickets off;
    
    # HSTS (optionnel mais recommandé)
    add_header Strict-Transport-Security "max-age=63072000" always;
    
    # Autres headers de sécurité
    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header Referrer-Policy "strict-origin-when-cross-origin";
    
    # OCSP Stapling
    ssl_stapling on;
    ssl_stapling_verify on;
    ssl_trusted_certificate /etc/letsencrypt/live/$DUCKDNS_DOMAIN/chain.pem;
    resolver 8.8.8.8 8.8.4.4 valid=300s;
    resolver_timeout 5s;
    
    # Racine du site
    root /opt/tradebox/web;
    index interface_v5.html index.html;
    
    # Gestion des erreurs
    error_page 404 /404.html;
    error_page 500 502 503 504 /50x.html;
    
    # Interface principale
    location / {
        try_files \$uri \$uri/ /interface_v5.html;
        
        # Cache pour les assets statiques
        location ~* \\.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2)\$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
            access_log off;
        }
    }
    
    # API Gateway
    location /api/ {
        proxy_pass http://127.0.0.1:8080/;
        proxy_set_header Host \$http_host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_set_header X-Forwarded-Host \$host;
        proxy_set_header X-Forwarded-Port \$server_port;
        
        # WebSocket support
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_read_timeout 86400;
        proxy_send_timeout 86400;
        
        # Timeouts
        proxy_connect_timeout 60s;
        proxy_buffering off;
    }
    
    # Webhook endpoint
    location /webhook/ {
        proxy_pass http://127.0.0.1:8090/;
        proxy_set_header Host \$http_host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        
        # Rate limiting pour webhooks
        limit_req zone=api burst=100 nodelay;
    }
    
    # Monitoring Grafana
    location /grafana/ {
        proxy_pass http://127.0.0.1:3000/;
        proxy_set_header Host \$http_host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        
        # WebSocket pour Grafana
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
    }
    
    # Health check
    location /health {
        access_log off;
        return 200 "TradBox v2.0 OK\\n";
        add_header Content-Type text/plain;
    }
    
    # Blocage des fichiers sensibles
    location ~ /\\. {
        deny all;
        access_log off;
        log_not_found off;
    }
    
    location ~ \\.(conf|json|key|pem|log)\$ {
        deny all;
        access_log off;
        log_not_found off;
    }
}
EOF
    
    # Activation de la nouvelle configuration
    ln -sf /etc/nginx/sites-available/tradebox-ssl /etc/nginx/sites-enabled/
    rm -f /etc/nginx/sites-enabled/default
    
    # Test de la configuration
    if nginx -t; then
        systemctl reload nginx
        log_success "Configuration Nginx SSL activée"
    else
        log_error "Erreur dans la configuration Nginx"
        return 1
    fi
}

create_monitoring_script() {
    log "📊 Création du script de monitoring DuckDNS..."
    
    cat > "$DUCKDNS_DIR/monitor.sh" << EOF
#!/bin/bash
#
# Script de monitoring DuckDNS/SSL TradBox
# =======================================
#

DOMAIN="$DUCKDNS_DOMAIN"
LOG_FILE="$DUCKDNS_DIR/monitor.log"
WEBHOOK_URL=""  # URL optionnelle pour notifications

log_msg() {
    echo "\$(date '+%Y-%m-%d %H:%M:%S') - \$1" >> "\$LOG_FILE"
}

# Vérification résolution DNS
check_dns() {
    local domain_ip=\$(nslookup "\$DOMAIN" 8.8.8.8 2>/dev/null | awk '/^Address: / { print \$2 }' | tail -n1)
    local public_ip=\$(curl -s --max-time 5 https://api.ipify.org)
    
    if [[ "\$domain_ip" == "\$public_ip" ]]; then
        log_msg "DNS OK: \$DOMAIN -> \$public_ip"
        return 0
    else
        log_msg "DNS ERREUR: \$DOMAIN -> \$domain_ip (attendu: \$public_ip)"
        return 1
    fi
}

# Vérification certificat SSL
check_ssl() {
    local expiry=\$(echo | openssl s_client -servername "\$DOMAIN" -connect "\$DOMAIN:443" 2>/dev/null | openssl x509 -noout -enddate 2>/dev/null | cut -d= -f2)
    
    if [[ -n "\$expiry" ]]; then
        local expiry_epoch=\$(date -d "\$expiry" +%s)
        local current_epoch=\$(date +%s)
        local days_left=\$(( (expiry_epoch - current_epoch) / 86400 ))
        
        if [[ \$days_left -gt 30 ]]; then
            log_msg "SSL OK: expire dans \$days_left jours"
            return 0
        else
            log_msg "SSL ATTENTION: expire dans \$days_left jours"
            return 1
        fi
    else
        log_msg "SSL ERREUR: impossible de vérifier le certificat"
        return 1
    fi
}

# Vérification connectivité HTTPS
check_https() {
    local http_code=\$(curl -s -o /dev/null -w "%{http_code}" "https://\$DOMAIN/health" --max-time 10)
    
    if [[ "\$http_code" == "200" ]]; then
        log_msg "HTTPS OK: code \$http_code"
        return 0
    else
        log_msg "HTTPS ERREUR: code \$http_code"
        return 1
    fi
}

# Exécution des vérifications
dns_status=0
ssl_status=0
https_status=0

check_dns || dns_status=1
check_ssl || ssl_status=1
check_https || https_status=1

# Rapport global
if [[ \$dns_status -eq 0 && \$ssl_status -eq 0 && \$https_status -eq 0 ]]; then
    log_msg "GLOBAL OK: Tous les services fonctionnent"
    exit 0
else
    log_msg "GLOBAL ERREUR: Problème détecté (DNS:\$dns_status SSL:\$ssl_status HTTPS:\$https_status)"
    exit 1
fi
EOF

    chmod +x "$DUCKDNS_DIR/monitor.sh"
    
    # Ajout du monitoring au cron (toutes les heures)
    (crontab -l 2>/dev/null; echo "0 * * * * $DUCKDNS_DIR/monitor.sh") | crontab -
    
    log_success "Script de monitoring créé"
}

test_final_configuration() {
    log "🧪 Test final de la configuration..."
    
    # Test initial DuckDNS
    "$DUCKDNS_DIR/duck.sh"
    sleep 10
    
    # Test DNS
    local domain_ip=$(nslookup "$DUCKDNS_DOMAIN" 8.8.8.8 | awk '/^Address: / { print $2 }' | tail -n1)
    local public_ip=$(get_public_ip)
    
    if [[ "$domain_ip" == "$public_ip" ]]; then
        log_success "Résolution DNS: OK"
    else
        log_warning "Résolution DNS: En attente de propagation"
    fi
    
    # Test HTTPS
    sleep 5
    if curl -s --max-time 10 "https://$DUCKDNS_DOMAIN/health" > /dev/null; then
        log_success "Accès HTTPS: OK"
    else
        log_warning "Accès HTTPS: Pas encore disponible"
    fi
    
    # Test monitoring
    "$DUCKDNS_DIR/monitor.sh"
    
    log_success "Configuration testée"
}

show_final_status() {
    echo -e "\n${GREEN}
╔══════════════════════════════════════════════════════════════════════════════════╗
║                          🎉 CONFIGURATION TERMINÉE! 🎉                          ║
╠══════════════════════════════════════════════════════════════════════════════════╣
║                                                                                  ║
║  🌐 Domaine configuré: https://$DUCKDNS_DOMAIN                     ║
║  🔒 Certificat SSL: Actif (renouvellement automatique)                          ║
║  🔄 Mise à jour IP: Toutes les 5 minutes                                        ║
║  📊 Monitoring: Toutes les heures                                               ║
║                                                                                  ║
║  📱 Votre TradBox est maintenant accessible depuis n'importe où!                ║
║                                                                                  ║
║  📋 Logs disponibles:                                                           ║
║     - DuckDNS: $DUCKDNS_DIR/duck.log                            ║
║     - Monitoring: $DUCKDNS_DIR/monitor.log                      ║
║     - Installation: $LOG_FILE                                   ║
║                                                                                  ║
╚══════════════════════════════════════════════════════════════════════════════════╝${NC}
"
}

# ═══ FONCTION PRINCIPALE ═══
main() {
    show_banner
    
    log "🚀 Démarrage de la configuration DuckDNS + SSL"
    
    check_requirements
    test_duckdns_token
    setup_duckdns_directory
    setup_cron_job
    
    # Première mise à jour
    log "🔄 Première mise à jour DuckDNS..."
    "$DUCKDNS_DIR/duck.sh"
    
    # Installation SSL
    install_ssl_certificate
    configure_nginx_ssl
    create_monitoring_script
    test_final_configuration
    
    show_final_status
    
    log_success "Configuration DuckDNS + SSL terminée avec succès!"
}

# Fonction pour usage en standalone
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi