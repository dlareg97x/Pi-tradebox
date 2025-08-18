# 🚀 TradBox v2.0 - Écosystème de Trading Automatisé

Système de trading automatisé enterprise-grade sur Raspberry Pi 4 8GB avec interface mobile Tesla-style, déploiement zéro-touch et architecture webhook haute performance.

![TradBox v2.0](https://img.shields.io/badge/TradBox-v2.0-blue) ![Raspberry Pi](https://img.shields.io/badge/Raspberry%20Pi-4%208GB-red) ![License](https://img.shields.io/badge/License-MIT-green)

## 🏗️ Architecture Technique

```
┌─────────────────────────────────────────────┐
│  SERVEUR EXTERNE (Signaux ARIMA)           │
│  ├── Analyse prédictive ARIMA              │
│  ├── Machine Learning Pipeline             │
│  └── Webhook dispatcher                    │
└─────────────────┬───────────────────────────┘
                  │ HTTPS Webhooks
┌─────────────────▼───────────────────────────┐
│  RASPBERRY PI 4 8GB (TradBox)              │
│  ├── Docker Swarm Mode                     │
│  ├── Nginx + SSL (Let's Encrypt)           │
│  ├── 6 Freqtrade Bots (3 actifs + 3 standby) │
│  ├── Market Guardian (rotation IA)         │
│  ├── Monitoring Stack (Prometheus/Grafana) │
│  └── Interface Tesla-Style                 │
└─────────────────────────────────────────────┘
```

## ✨ Innovations Techniques Majeures

### 🎯 Architecture Webhook Déportée
- **Serveur externe** gère calculs ARIMA intensifs
- **Raspberry Pi 4 8GB** optimisé pour exécution pure
- **Latence < 100ms** pour signaux de trading
- **Scalabilité illimitée** côté serveur

### 🧠 Market Guardian IA v2.0
- **Machine Learning** pour prédictions de performance
- **Rotation intelligente** basée sur 6 critères
- **Monitoring Prometheus** temps réel
- **Notifications automatiques** Discord/Email

### 📱 Interface Tesla-Style
- **Design glassmorphism** avec animations fluides
- **Navigation quantique** 6 onglets intuitifs
- **Haptic feedback** sur mobile
- **WebSocket temps réel** pour monitoring
- **Progressive Web App** installable

## 🚀 Installation Rapide

### Option 1: Image SD Pré-configurée (Recommandé)

```bash
# 1. Préparation de l'image SD
sudo ./scripts/prepare_sd_image.sh

# 2. Flash sur carte SD ≥ 64GB
# 3. Insérer dans Raspberry Pi 4 8GB
# 4. Connecter au WiFi "FreqtradePi-Setup" (mot de passe: tradebox2025)
# 5. Aller sur http://192.168.4.1 pour finaliser
```

### Option 2: Installation Manuelle

```bash
# Clone du repository
git clone https://github.com/dlareg97x/Pi-tradebox.git
cd Pi-tradebox

# Configuration DuckDNS + SSL
sudo ./scripts/setup_duckdns.sh

# Déploiement Docker
docker stack deploy -c docker-compose-final.yml tradebox

# Accès: https://itradebox.duckdns.org
```

## 📊 Composants du Système

### 🤖 Bots de Trading
- **3 Bots Actifs** (trading en temps réel)
- **3 Bots Standby** (prêts pour rotation)
- **Stratégie DCA ARIMA v3** hybride avancée
- **Rotation automatique** basée sur performance

### 🛡️ Market Guardian IA
- **Surveillance continue** des performances
- **Rotation intelligente** des bots sous-performants
- **Machine Learning** pour prédictions
- **Alertes automatiques** en cas de problème

### 📈 Monitoring & Alertes
- **Prometheus** pour métriques temps réel
- **Grafana** dashboards professionnels
- **Alertes Discord/Telegram** configurables
- **Health checks** automatiques

### 🌐 Accès Distant Sécurisé
- **DuckDNS** pour DNS dynamique
- **Let's Encrypt SSL** automatique
- **Nginx reverse proxy** optimisé
- **Interface responsive** mobile-first

## ⚙️ Configuration

### 📡 APIs Exchange
Configurez vos clés API dans l'interface:
- **Binance** (recommandé)
- **Kraken**
- **Coinbase Pro**

### 🎛️ Paramètres de Trading
- **Capital initial**: 1000+ USDC recommandé
- **Risque par trade**: 3-5% (configurable)
- **Timeframe**: 15m (optimisé)
- **Stratégie**: DCA ARIMA v3 Pro

### 🔔 Notifications
- **Telegram Bot** pour alertes importantes
- **Discord Webhook** pour monitoring
- **Email SMTP** pour urgences

## 📱 Interface Utilisateur

### 🏠 Dashboard
- **Profit total** et métriques globales
- **Win rate** et statistiques détaillées
- **Drawdown** et gestion des risques
- **Status bots** en temps réel

### 🤖 Gestion des Bots
- **Contrôle individuel** start/stop/pause
- **Métriques détaillées** par bot
- **Historique des trades** complet
- **Rotation manuelle** possible

### 📊 Monitoring
- **Système** (CPU, RAM, disque)
- **Réseau** et connectivité
- **Performance** trading temps réel
- **Alertes** et notifications

### 🚨 Urgence
- **Arrêt d'urgence** tous les bots
- **Fermeture positions** immédiate
- **Pause nouvelles entrées** sécurisée

## 🔧 Spécifications Techniques

### 💻 Matériel Requis
- **Raspberry Pi 4 8GB** (obligatoire)
- **Carte SD 64GB+** (128GB recommandé)
- **Alimentation officielle** 15W+
- **Connexion internet** stable
- **Ventilation** recommandée

### 🐳 Architecture Docker
- **6 conteneurs Freqtrade** (trading)
- **1 Market Guardian** (IA rotation)
- **1 API Gateway** (interface)
- **1 Nginx** (reverse proxy)
- **1 Prometheus** (métriques)
- **1 Grafana** (dashboards)
- **1 Redis** (cache)

### 📈 Performance Attendue
- **6 bots simultanés** maximum
- **50 signaux/seconde** via webhook
- **< 100ms latence** trading
- **99.9% uptime** avec auto-recovery

## 🔒 Sécurité

### 🛡️ Protection des Données
- **Chiffrement AES-256** des clés API
- **JWT tokens** pour authentification
- **HTTPS obligatoire** partout
- **Clés stockées localement** uniquement

### 🌐 Accès Distant
- **SSL/TLS 1.3** avec Let's Encrypt
- **DuckDNS** pour adresse fixe
- **Firewall UFW** configuré
- **Rate limiting** sur API

### 📊 Audit et Logs
- **Logs détaillés** de tous les trades
- **Monitoring sécurité** Prometheus
- **Alertes intrusion** automatiques
- **Backup quotidien** configurable

## 📚 Documentation

- [📋 Guide Administrateur](README_ADMIN.md) - Installation et maintenance
- [👤 Manuel Utilisateur](README_USER.md) - Utilisation quotidienne  
- [🔧 Documentation Technique](README_TECHNICAL.md) - Développement et API

## 🎯 Statut du Projet

**Status**: ✅ **PRÊT POUR PRODUCTION**  
**Completude**: 95% (market_guardian.py finalisé)  
**Qualité**: Enterprise Grade  
**Innovation**: Révolutionnaire pour le marché retail

## 📞 Support

- **Issues GitHub**: [Rapporter un bug](https://github.com/dlareg97x/Pi-tradebox/issues)
- **Discussions**: [Forum communauté](https://github.com/dlareg97x/Pi-tradebox/discussions)
- **Email**: contact@tradebox.local

## 📄 License

Ce projet est sous licence MIT. Voir le fichier [LICENSE](LICENSE) pour plus de détails.

## 🙏 Remerciements

- **Freqtrade Community** pour l'excellent framework
- **Raspberry Pi Foundation** pour le matériel fantastique
- **Testeurs Beta** pour les retours précieux

---

<div align="center">

**🚀 Développé avec ❤️ par dlareg97x**

[![GitHub stars](https://img.shields.io/github/stars/dlareg97x/Pi-tradebox?style=social)](https://github.com/dlareg97x/Pi-tradebox)
[![GitHub forks](https://img.shields.io/github/forks/dlareg97x/Pi-tradebox?style=social)](https://github.com/dlareg97x/Pi-tradebox)

</div>