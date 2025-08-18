# 🔧 TradBox v2.0 - Documentation Technique

Documentation complète pour développeurs et contributeurs.

## 🏗️ Architecture Système

### Vue d'Ensemble

```
┌─────────────────────────────────────────────────────────────────┐
│                    TRADBOX v2.0 ARCHITECTURE                   │
├─────────────────────────────────────────────────────────────────┤
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐             │
│  │   CLIENT    │  │   NGINX     │  │   DOCKER    │             │
│  │   MOBILE    │◄─┤ REVERSE PROXY │◄─┤   SWARM     │             │
│  │   TESLA UI  │  │  SSL/HTTPS  │  │   STACK     │             │
│  └─────────────┘  └─────────────┘  └─────────────┘             │
│                                                                 │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐             │
│  │ FREQTRADE   │  │   MARKET    │  │    API      │             │
│  │   BOTS      │  │  GUARDIAN   │  │  GATEWAY    │             │
│  │  (3+3)      │  │     AI      │  │   + WS      │             │
│  └─────────────┘  └─────────────┘  └─────────────┘             │
│                                                                 │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐             │
│  │ PROMETHEUS  │  │   GRAFANA   │  │    REDIS    │             │
│  │ MONITORING  │  │ DASHBOARD   │  │    CACHE    │             │
│  │   STACK     │  │   + ALERTS  │  │  + SESSION  │             │
│  └─────────────┘  └─────────────┘  └─────────────┘             │
└─────────────────────────────────────────────────────────────────┘
```

### Stack Technologique

#### Backend
- **Python 3.9+**: Langage principal
- **FastAPI**: API REST moderne et WebSocket
- **Docker Swarm**: Orchestration containers
- **Redis**: Cache et sessions
- **Nginx**: Reverse proxy SSL

#### Trading
- **Freqtrade**: Framework de trading
- **CCXT**: Connexions exchanges
- **pandas/numpy**: Analyse données
- **scikit-learn**: Machine Learning
- **pmdarima**: Modèles ARIMA

#### Monitoring
- **Prometheus**: Métriques système
- **Grafana**: Dashboards visualisation
- **Alertmanager**: Gestion alertes

#### Frontend
- **HTML5/CSS3**: Interface base
- **JavaScript ES6+**: Logique client
- **WebSocket**: Communication temps réel
- **PWA**: Application web progressive

## 📁 Structure du Projet

```
Pi-tradebox/
├── 📁 config/                     # Configurations bots
│   ├── config_bot1.json          # Bot 1 actif
│   ├── config_bot2.json          # Bot 2 actif  
│   ├── config_bot3.json          # Bot 3 actif
│   ├── config_bot4.json          # Bot 4 standby
│   ├── config_bot5.json          # Bot 5 standby
│   └── config_bot6.json          # Bot 6 standby
├── 📁 strategies/                 # Stratégies trading
│   └── DCA_ARIMA_v3_pro3.py      # Stratégie principale
├── 📁 web/                       # Interface utilisateur
│   ├── interface_v5.html         # Interface Tesla-style
│   ├── tradebox_api_config.js    # Configuration API
│   └── wifi_setup_mobile.html    # Setup initial WiFi
├── 📁 api/                       # Backend API
│   ├── main.py                   # API principale
│   ├── auth.py                   # Authentification
│   ├── bots.py                   # Gestion bots
│   └── monitoring.py             # Métriques
├── 📁 webhook/                   # Récepteur webhooks
│   └── receiver.py               # Traitement signaux
├── 📁 monitoring/                # Configuration monitoring
│   ├── prometheus.yml            # Config Prometheus
│   └── grafana/                  # Dashboards Grafana
├── 📁 nginx/                     # Configuration proxy
│   └── nginx.conf                # Config SSL/HTTPS
├── 📁 scripts/                   # Scripts installation
│   ├── prepare_sd_image.sh       # Préparation SD
│   └── setup_duckdns.sh          # Configuration DNS
├── 📁 docker/                    # Dockerfiles
├── market_guardian.py            # IA rotation bots
├── docker-compose-final.yml      # Stack production
└── README*.md                    # Documentation
```

## 🐳 Architecture Docker

### Services et Ports

```yaml
Services:
  nginx:80,443              # Reverse proxy SSL
  freqtrade_bot1:8081       # Bot trading 1
  freqtrade_bot2:8082       # Bot trading 2  
  freqtrade_bot3:8083       # Bot trading 3
  market_guardian:8091      # IA rotation + metrics
  api_gateway:8080          # API REST + WebSocket
  webhook_receiver:8090     # Réception signaux
  prometheus:9090           # Métriques système
  grafana:3000              # Dashboards
  redis:6379                # Cache + sessions
```

### Volumes Persistants

```yaml
Volumes:
  - ./config:/app/config                    # Configurations
  - ./strategies:/app/strategies            # Stratégies
  - ./logs:/app/logs                        # Logs système
  - ./data:/app/data                        # Données trading
  - prometheus_data:/prometheus             # Métriques
  - grafana_data:/var/lib/grafana          # Dashboards
  - redis_data:/data                        # Cache Redis
```

### Réseau Interne

```yaml
Network: tradebox_network (bridge)
Subnet: 172.20.0.0/16
Communication interne uniquement
```

## 🔌 API Documentation

### Authentification

#### JWT Token Flow
```javascript
POST /api/v1/auth/login
{
  "username": "user",
  "password": "password"
}
→ Response: {
  "access_token": "jwt_token",
  "refresh_token": "refresh_token",
  "expires_in": 3600
}
```

#### Headers Requis
```http
Authorization: Bearer <jwt_token>
Content-Type: application/json
```

### Endpoints Principaux

#### Bots Management
```javascript
// Status de tous les bots
GET /api/v1/bots/status
→ {
  "bots": {
    "bot1": {
      "id": "bot1",
      "name": "TradBox_Bot1_Active",
      "status": "active",
      "profit_ratio": 0.0523,
      "win_rate": 0.68,
      "trades_count": 47,
      "drawdown": -0.032
    }
  }
}

// Détails d'un bot spécifique
GET /api/v1/bots/{bot_id}

// Actions sur les bots
POST /api/v1/bots/{bot_id}/start
POST /api/v1/bots/{bot_id}/stop  
POST /api/v1/bots/{bot_id}/pause
```

#### Market Guardian
```javascript
// Status du Market Guardian
GET /api/v1/guardian/status
→ {
  "status": "active",
  "last_rotation": "2025-01-15T10:30:00Z",
  "rotation_count": 3,
  "ai_model_accuracy": 0.87
}

// Historique des rotations
GET /api/v1/guardian/history

// Forcer une rotation
POST /api/v1/guardian/rotate
{
  "bot_id": "bot1",
  "replacement_id": "bot4", 
  "reason": "manual_override"
}
```

#### Trading Data
```javascript
// Trades actifs
GET /api/v1/trades/active

// Historique des trades
GET /api/v1/trades/history?limit=100

// Fermeture trade
POST /api/v1/trades/{trade_id}/close
```

#### System Monitoring
```javascript
// Métriques système
GET /api/v1/monitoring/system
→ {
  "cpu_usage": 45.2,
  "memory_usage": 62.1,
  "temperature": 58.3,
  "disk_usage": 34.7
}

// Métriques performance
GET /api/v1/monitoring/performance?period=24h

// Alertes actives
GET /api/v1/monitoring/alerts
```

### WebSocket Events

#### Connexion
```javascript
const ws = new WebSocket('wss://itradebox.duckdns.org/api/ws');

// Authentification
ws.send(JSON.stringify({
  type: 'auth',
  token: 'jwt_token'
}));
```

#### Events Reçus
```javascript
// Mise à jour bot
{
  "type": "bot_update",
  "bot_id": "bot1",
  "metrics": { ... }
}

// Nouveau trade
{
  "type": "trade_update", 
  "action": "opened",
  "trade": { ... }
}

// Rotation effectuée
{
  "type": "rotation_event",
  "old_bot": "bot1",
  "new_bot": "bot4",
  "reason": "performance_threshold"
}

// Alerte système
{
  "type": "system_alert",
  "level": "warning",
  "message": "High temperature detected"
}
```

## 🤖 Market Guardian IA

### Architecture ML

#### Modèle de Prédiction
```python
# Utilise RandomForestRegressor
Features: [
  'profit_ratio',      # Ratio profit/perte
  'win_rate',          # Taux de réussite  
  'avg_duration',      # Durée moyenne trades
  'drawdown',          # Perte maximale
  'sharpe_ratio',      # Ratio Sharpe
  'volatility',        # Volatilité
  'trades_count'       # Nombre de trades
]

Target: performance_score (0-1)
```

#### Critères de Rotation
```python
rotation_criteria = {
  'performance_weight': 0.3,    # Performance globale
  'consistency_weight': 0.25,   # Régularité gains
  'risk_weight': 0.2,           # Gestion risques
  'volatility_weight': 0.15,    # Stabilité
  'trend_weight': 0.1           # Tendance évolution
}
```

#### Seuils de Performance
```python
thresholds = {
  'min_profit_ratio': -0.05,    # -5% minimum
  'min_win_rate': 0.35,         # 35% minimum
  'max_drawdown': -0.15,        # -15% maximum
  'min_sharpe': 0.5,            # Sharpe minimum
  'max_volatility': 0.3         # 30% volatilité max
}
```

### Algorithme de Rotation

```python
def should_rotate_bot(bot_metrics):
    """
    Détermine si un bot doit être remplacé
    """
    failures = 0
    
    if bot_metrics.profit_ratio < -0.05:
        failures += 1
    if bot_metrics.win_rate < 0.35:
        failures += 1  
    if bot_metrics.drawdown < -0.15:
        failures += 1
    if bot_metrics.sharpe_ratio < 0.5:
        failures += 1
    if bot_metrics.volatility > 0.3:
        failures += 1
        
    return failures >= 2  # Au moins 2 critères défaillants
```

## 🔒 Sécurité

### Chiffrement

#### Clés API Exchange
```python
from cryptography.fernet import Fernet

# Chiffrement AES-256
key = Fernet.generate_key()
f = Fernet(key)

# Stockage chiffré
encrypted_api_key = f.encrypt(api_key.encode())
```

#### JWT Tokens
```python
import jwt

# Génération token
token = jwt.encode({
  'user_id': user_id,
  'exp': datetime.utcnow() + timedelta(hours=1),
  'scope': ['trading', 'monitoring']
}, secret_key, algorithm='HS256')
```

### HTTPS/SSL

#### Configuration Nginx
```nginx
# Force HTTPS
if ($scheme = http) {
    return 301 https://$server_name$request_uri;
}

# Headers sécurité
add_header Strict-Transport-Security "max-age=31536000";
add_header X-Frame-Options DENY;
add_header X-Content-Type-Options nosniff;
add_header X-XSS-Protection "1; mode=block";
```

#### Let's Encrypt Auto-Renewal
```bash
# Renouvellement automatique
0 2 * * * certbot renew --quiet --pre-hook "systemctl stop nginx" --post-hook "systemctl start nginx"
```

## 📊 Métriques Prometheus

### Métriques Personnalisées

```python
from prometheus_client import Gauge, Counter, Histogram

# Métriques Market Guardian
bot_performance = Gauge(
    'tradebox_bot_performance',
    'Performance score par bot',
    ['bot_id', 'metric']
)

rotation_counter = Counter(
    'tradebox_rotations_total',
    'Nombre total de rotations',
    ['reason']
)

# Métriques Trading
trade_duration = Histogram(
    'tradebox_trade_duration_seconds',
    'Durée des trades',
    ['bot_id', 'pair']
)

profit_gauge = Gauge(
    'tradebox_profit_ratio',
    'Ratio profit par bot',
    ['bot_id']
)
```

### Requêtes PromQL Utiles

```promql
# Profit total tous bots
sum(tradebox_profit_ratio)

# Win rate moyen
avg(tradebox_bot_performance{metric="win_rate"})

# Taux de rotation par heure
rate(tradebox_rotations_total[1h])

# Latence API moyenne
rate(tradebox_api_response_time_sum[5m]) / 
rate(tradebox_api_response_time_count[5m])
```

## 🚀 Développement

### Setup Environnement

```bash
# Clone repository
git clone https://github.com/dlareg97x/Pi-tradebox.git
cd Pi-tradebox

# Python virtual environment  
python3 -m venv venv
source venv/bin/activate

# Installation dépendances
pip install -r requirements.txt

# Variables d'environnement
cp .env.example .env
# Éditer .env avec vos paramètres
```

### Requirements.txt
```txt
# Core Framework
fastapi==0.104.1
uvicorn[standard]==0.24.0
websockets==12.0

# Trading
freqtrade==2023.11
ccxt==4.1.48
pandas==2.1.3
numpy==1.24.4
TA-Lib==0.4.28

# Machine Learning
scikit-learn==1.3.2
pmdarima==2.0.4
joblib==1.3.2

# Database & Cache
redis==5.0.1
aioredis==2.0.1

# Monitoring
prometheus-client==0.19.0
psutil==5.9.6

# Security
cryptography==41.0.7
PyJWT==2.8.0
passlib[bcrypt]==1.7.4

# Utils
aiohttp==3.9.1
pydantic==2.5.0
python-multipart==0.0.6
```

### Tests

```bash
# Tests unitaires
pytest tests/

# Tests d'intégration
pytest tests/integration/

# Tests API
pytest tests/api/

# Coverage
pytest --cov=app tests/
```

### Déploiement

#### Local Development
```bash
# API Gateway
cd api/
uvicorn main:app --reload --port 8080

# Market Guardian
python market_guardian.py

# Interface web
cd web/
python -m http.server 8000
```

#### Production Docker
```bash
# Build images
docker-compose -f docker-compose-final.yml build

# Deploy stack
docker stack deploy -c docker-compose-final.yml tradebox

# Update service
docker service update tradebox_market_guardian
```

## 🐛 Debug et Logs

### Structure des Logs

```
/opt/tradebox/logs/
├── market_guardian.log         # IA rotation
├── api_gateway.log            # API REST/WS
├── webhook_receiver.log       # Signaux externes
├── bot1_trading.log           # Bot 1
├── bot2_trading.log           # Bot 2
├── bot3_trading.log           # Bot 3
└── system.log                 # Système général
```

### Niveaux de Log

```python
import logging

# Configuration
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s | %(levelname)s | %(name)s | %(message)s'
)

# Utilisation
logger = logging.getLogger(__name__)
logger.debug("Message debug détaillé")
logger.info("Information générale")
logger.warning("Avertissement non-critique")
logger.error("Erreur nécessitant attention")
logger.critical("Erreur critique système")
```

### Debug Market Guardian

```bash
# Logs détaillés
export DEBUG_ENABLED=true
python market_guardian.py

# Test ML model
python -c "
from market_guardian import MarketGuardianAI
guardian = MarketGuardianAI()
guardian.train_ml_model()
"
```

### Debug API

```bash
# Mode développement avec auto-reload
uvicorn api.main:app --reload --log-level debug

# Test endpoints
curl -X GET https://itradebox.duckdns.org/api/v1/bots/status \
     -H "Authorization: Bearer $JWT_TOKEN"
```

## 🔧 Contribution

### Standards de Code

#### Python (PEP 8)
```python
# Naming conventions
class MarketGuardian:           # PascalCase classes
def calculate_performance():    # snake_case functions
CONSTANT_VALUE = "value"        # UPPER_CASE constants

# Docstrings
def function_example(param: int) -> bool:
    """
    Description courte de la fonction.
    
    Args:
        param: Description du paramètre
        
    Returns:
        Description du retour
        
    Raises:
        ValueError: Conditions d'erreur
    """
    return True
```

#### JavaScript (ES6+)
```javascript
// Naming conventions
class APIManager {              // PascalCase classes
const functionName = () => {};  // camelCase functions
const CONSTANT_VALUE = 'value'; // UPPER_CASE constants

// Documentation JSDoc
/**
 * Description de la fonction
 * @param {string} param - Description paramètre
 * @returns {Promise<Object>} Description retour
 */
async function exampleFunction(param) {
    return {};
}
```

### Git Workflow

```bash
# Feature branch
git checkout -b feature/new-market-indicator
git commit -m "feat: add RSI indicator to Market Guardian"
git push origin feature/new-market-indicator

# Pull Request
# Créer PR avec description détaillée
# Code review requis
# Tests automatiques passent

# Merge
git checkout main
git merge feature/new-market-indicator
git tag v2.1.0
```

### Tests Requis

```python
# Test unitaire exemple
import pytest
from market_guardian import MarketGuardianAI

def test_performance_calculation():
    guardian = MarketGuardianAI()
    metrics = BotMetrics(
        profit_ratio=0.05,
        win_rate=0.6,
        # ... autres métriques
    )
    
    score = guardian.calculate_performance_score(metrics)
    assert 0 <= score <= 1
    assert isinstance(score, float)
```

## 📚 Ressources Supplémentaires

### Documentation Externe
- [Freqtrade Documentation](https://www.freqtrade.io/en/stable/)
- [FastAPI Documentation](https://fastapi.tiangolo.com/)
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Docker Swarm Documentation](https://docs.docker.com/engine/swarm/)

### Outils Utiles
- **Docker Desktop**: Interface graphique Docker
- **Postman**: Tests API REST
- **Redis CLI**: Debug cache Redis
- **Grafana**: Dashboards personnalisés

### Communauté
- **GitHub Issues**: [Reporter bugs](https://github.com/dlareg97x/Pi-tradebox/issues)
- **Discussions**: [Forum développeurs](https://github.com/dlareg97x/Pi-tradebox/discussions)
- **Discord**: Serveur communauté (lien dans README)

---

**🔧 Documentation maintenue par l'équipe TradBox v2.0**

*Pour suggestions d'amélioration ou corrections, ouvrir une issue GitHub.*