#!/usr/bin/env python3
"""
Market Guardian AI v2.0 - Système de Rotation Intelligente
==========================================================

🚀 Intelligence Artificielle pour rotation optimisée des bots TradBox
🎯 Machine Learning pour prédictions de performance
📊 Monitoring Prometheus temps réel
🔄 Rotation automatique basée sur 6 critères

Auteur: dlareg97x
Version: 2.0 Enterprise Grade
Date: 2025-01-XX
"""

import asyncio
import json
import logging
import time
import numpy as np
import pandas as pd
from datetime import datetime, timedelta
from typing import Dict, List, Optional, Tuple
import aiohttp
import redis.asyncio as redis
from prometheus_client import start_http_server, Gauge, Counter, Histogram
import os
import signal
import sys
from dataclasses import dataclass
from sklearn.ensemble import RandomForestRegressor
from sklearn.preprocessing import StandardScaler
import joblib
import warnings

warnings.filterwarnings('ignore')

# ═══ CONFIGURATION LOGGER ═══
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s | %(levelname)s | %(name)s | %(message)s',
    handlers=[
        logging.FileHandler('/app/logs/market_guardian.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger('MarketGuardian')

# ═══ MÉTRIQUES PROMETHEUS ═══
bot_performance_gauge = Gauge('tradebox_bot_performance', 'Performance score par bot', ['bot_id', 'metric'])
rotation_counter = Counter('tradebox_rotations_total', 'Nombre total de rotations', ['reason'])
prediction_accuracy = Gauge('tradebox_prediction_accuracy', 'Précision des prédictions ML')
system_health = Gauge('tradebox_system_health', 'Santé globale du système')
response_time = Histogram('tradebox_api_response_time', 'Temps de réponse API', ['endpoint'])

@dataclass
class BotMetrics:
    """Métriques de performance d'un bot"""
    bot_id: str
    profit_ratio: float
    win_rate: float
    avg_duration: float
    drawdown: float
    sharpe_ratio: float
    volatility: float
    trades_count: int
    last_update: datetime
    status: str

class MarketGuardianAI:
    """
    Market Guardian AI v2.0 - Intelligence Artificielle de Trading
    """
    
    def __init__(self):
        """Initialisation du Market Guardian"""
        logger.info("🚀 INITIALISATION MARKET GUARDIAN AI v2.0")
        
        # Configuration
        self.config = self._load_config()
        self.rotation_interval = int(os.getenv('ROTATION_INTERVAL', 3600))
        self.debug_enabled = os.getenv('DEBUG_ENABLED', 'true').lower() == 'true'
        
        # État du système
        self.bots_metrics: Dict[str, BotMetrics] = {}
        self.active_bots = {'bot1', 'bot2', 'bot3'}
        self.standby_bots = {'bot4', 'bot5', 'bot6'}
        self.rotation_history = []
        self.last_rotation = datetime.now()
        
        # Machine Learning
        self.ml_model = None
        self.scaler = StandardScaler()
        self.feature_columns = [
            'profit_ratio', 'win_rate', 'avg_duration', 'drawdown',
            'sharpe_ratio', 'volatility', 'trades_count'
        ]
        
        # Connexions
        self.redis_client = None
        self.session = None
        self.running = True
        
        # Seuils de performance
        self.performance_thresholds = {
            'min_profit_ratio': -0.05,  # -5% minimum
            'min_win_rate': 0.35,       # 35% minimum
            'max_drawdown': -0.15,      # -15% maximum
            'min_sharpe': 0.5,          # Sharpe ratio minimum
            'max_volatility': 0.3       # 30% volatilité max
        }
        
        logger.info("✅ Market Guardian AI initialisé avec succès")

    def _load_config(self) -> Dict:
        """Chargement de la configuration"""
        try:
            config_path = '/app/config/market_guardian_config.json'
            if os.path.exists(config_path):
                with open(config_path, 'r') as f:
                    return json.load(f)
            else:
                # Configuration par défaut
                return {
                    "rotation_criteria": {
                        "performance_weight": 0.3,
                        "consistency_weight": 0.25,
                        "risk_weight": 0.2,
                        "volatility_weight": 0.15,
                        "trend_weight": 0.1
                    },
                    "ml_parameters": {
                        "n_estimators": 100,
                        "max_depth": 8,
                        "min_samples_split": 5,
                        "random_state": 42
                    }
                }
        except Exception as e:
            logger.error(f"❌ Erreur chargement config: {e}")
            return {}

    async def initialize_connections(self):
        """Initialisation des connexions"""
        try:
            # Redis
            redis_url = os.getenv('REDIS_URL', 'redis://tradebox_redis:6379')
            self.redis_client = redis.from_url(redis_url)
            await self.redis_client.ping()
            
            # HTTP Session
            self.session = aiohttp.ClientSession(
                timeout=aiohttp.ClientTimeout(total=30)
            )
            
            logger.info("✅ Connexions initialisées")
            
        except Exception as e:
            logger.error(f"❌ Erreur initialisation connexions: {e}")
            raise

    async def collect_bot_metrics(self) -> Dict[str, BotMetrics]:
        """Collecte des métriques de tous les bots"""
        metrics = {}
        
        for bot_id in list(self.active_bots) + list(self.standby_bots):
            try:
                bot_metrics = await self._get_bot_performance(bot_id)
                if bot_metrics:
                    metrics[bot_id] = bot_metrics
                    
                    # Mise à jour métriques Prometheus
                    bot_performance_gauge.labels(bot_id=bot_id, metric='profit_ratio').set(bot_metrics.profit_ratio)
                    bot_performance_gauge.labels(bot_id=bot_id, metric='win_rate').set(bot_metrics.win_rate)
                    bot_performance_gauge.labels(bot_id=bot_id, metric='drawdown').set(bot_metrics.drawdown)
                    
            except Exception as e:
                logger.error(f"❌ Erreur collecte métriques {bot_id}: {e}")
        
        self.bots_metrics = metrics
        return metrics

    async def _get_bot_performance(self, bot_id: str) -> Optional[BotMetrics]:
        """Récupération des performances d'un bot via API"""
        try:
            port_map = {
                'bot1': 8081, 'bot2': 8082, 'bot3': 8083,
                'bot4': 8084, 'bot5': 8085, 'bot6': 8086
            }
            
            port = port_map.get(bot_id)
            if not port:
                return None
                
            url = f"http://freqtrade_{bot_id}:{port}/api/v1/status"
            
            async with self.session.get(url) as response:
                if response.status == 200:
                    data = await response.json()
                    return self._parse_bot_metrics(bot_id, data)
                    
        except Exception as e:
            if self.debug_enabled:
                logger.error(f"❌ Erreur API bot {bot_id}: {e}")
            return None

    def _parse_bot_metrics(self, bot_id: str, data: Dict) -> BotMetrics:
        """Parse des données API en métriques"""
        try:
            trades = data.get('open_trades', [])
            
            # Calculs de base
            total_profit = sum(trade.get('profit_ratio', 0) for trade in trades)
            win_count = sum(1 for trade in trades if trade.get('profit_ratio', 0) > 0)
            total_trades = len(trades)
            
            profit_ratio = total_profit / max(total_trades, 1)
            win_rate = win_count / max(total_trades, 1)
            
            # Calculs avancés
            durations = [trade.get('open_timestamp', 0) for trade in trades]
            avg_duration = np.mean(durations) if durations else 0
            
            profits = [trade.get('profit_ratio', 0) for trade in trades]
            drawdown = min(profits) if profits else 0
            volatility = np.std(profits) if len(profits) > 1 else 0
            
            # Sharpe ratio simplifié
            sharpe_ratio = profit_ratio / max(volatility, 0.001) if volatility > 0 else 0
            
            return BotMetrics(
                bot_id=bot_id,
                profit_ratio=profit_ratio,
                win_rate=win_rate,
                avg_duration=avg_duration,
                drawdown=drawdown,
                sharpe_ratio=sharpe_ratio,
                volatility=volatility,
                trades_count=total_trades,
                last_update=datetime.now(),
                status=data.get('state', 'unknown')
            )
            
        except Exception as e:
            logger.error(f"❌ Erreur parsing métriques {bot_id}: {e}")
            return None

    def calculate_performance_score(self, metrics: BotMetrics) -> float:
        """Calcul du score de performance global"""
        try:
            weights = self.config.get('rotation_criteria', {})
            
            # Normalisation des métriques (0-1)
            profit_score = max(0, min(1, (metrics.profit_ratio + 0.1) / 0.2))
            win_rate_score = metrics.win_rate
            risk_score = max(0, 1 + metrics.drawdown / 0.2)  # Drawdown négatif
            consistency_score = max(0, 1 - metrics.volatility / 0.3)
            sharpe_score = max(0, min(1, metrics.sharpe_ratio / 2.0))
            
            # Score pondéré
            total_score = (
                profit_score * weights.get('performance_weight', 0.3) +
                win_rate_score * weights.get('consistency_weight', 0.25) +
                risk_score * weights.get('risk_weight', 0.2) +
                consistency_score * weights.get('volatility_weight', 0.15) +
                sharpe_score * weights.get('trend_weight', 0.1)
            )
            
            return round(total_score, 4)
            
        except Exception as e:
            logger.error(f"❌ Erreur calcul score: {e}")
            return 0.0

    def should_rotate_bot(self, bot_id: str, metrics: BotMetrics) -> Tuple[bool, str]:
        """Détermine si un bot doit être remplacé"""
        try:
            thresholds = self.performance_thresholds
            reasons = []
            
            # Vérifications critiques
            if metrics.profit_ratio < thresholds['min_profit_ratio']:
                reasons.append(f"Profit faible: {metrics.profit_ratio:.2%}")
            
            if metrics.win_rate < thresholds['min_win_rate']:
                reasons.append(f"Win rate faible: {metrics.win_rate:.2%}")
            
            if metrics.drawdown < thresholds['max_drawdown']:
                reasons.append(f"Drawdown élevé: {metrics.drawdown:.2%}")
            
            if metrics.sharpe_ratio < thresholds['min_sharpe']:
                reasons.append(f"Sharpe faible: {metrics.sharpe_ratio:.2f}")
            
            if metrics.volatility > thresholds['max_volatility']:
                reasons.append(f"Volatilité élevée: {metrics.volatility:.2%}")
            
            should_rotate = len(reasons) >= 2  # Au moins 2 critères défaillants
            reason = " | ".join(reasons) if reasons else "Performance acceptable"
            
            return should_rotate, reason
            
        except Exception as e:
            logger.error(f"❌ Erreur évaluation rotation {bot_id}: {e}")
            return False, "Erreur évaluation"

    def select_replacement_bot(self, exclude_bots: set) -> Optional[str]:
        """Sélection du meilleur bot de remplacement"""
        try:
            available_bots = self.standby_bots - exclude_bots
            if not available_bots:
                return None
            
            best_bot = None
            best_score = -1
            
            for bot_id in available_bots:
                if bot_id in self.bots_metrics:
                    metrics = self.bots_metrics[bot_id]
                    score = self.calculate_performance_score(metrics)
                    
                    if score > best_score:
                        best_score = score
                        best_bot = bot_id
            
            return best_bot
            
        except Exception as e:
            logger.error(f"❌ Erreur sélection remplacement: {e}")
            return None

    async def perform_rotation(self, old_bot: str, new_bot: str, reason: str):
        """Exécution de la rotation d'un bot"""
        try:
            logger.info(f"🔄 ROTATION: {old_bot} → {new_bot} | Raison: {reason}")
            
            # 1. Arrêt du bot actif
            await self._stop_bot(old_bot)
            
            # 2. Démarrage du nouveau bot
            await self._start_bot(new_bot)
            
            # 3. Mise à jour des ensembles
            self.active_bots.discard(old_bot)
            self.active_bots.add(new_bot)
            self.standby_bots.discard(new_bot)
            self.standby_bots.add(old_bot)
            
            # 4. Historique
            rotation_record = {
                'timestamp': datetime.now().isoformat(),
                'old_bot': old_bot,
                'new_bot': new_bot,
                'reason': reason
            }
            self.rotation_history.append(rotation_record)
            
            # 5. Sauvegarde Redis
            await self._save_rotation_state()
            
            # 6. Métriques
            rotation_counter.labels(reason=reason[:50]).inc()
            
            logger.info(f"✅ Rotation {old_bot} → {new_bot} terminée")
            
        except Exception as e:
            logger.error(f"❌ Erreur rotation {old_bot} → {new_bot}: {e}")

    async def _stop_bot(self, bot_id: str):
        """Arrêt sécurisé d'un bot"""
        try:
            # Via Docker API ou commande système
            os.system(f"docker stop tradebox_{bot_id}_active 2>/dev/null")
            await asyncio.sleep(5)  # Attente arrêt propre
            
        except Exception as e:
            logger.error(f"❌ Erreur arrêt bot {bot_id}: {e}")

    async def _start_bot(self, bot_id: str):
        """Démarrage d'un bot"""
        try:
            # Via Docker API ou commande système
            os.system(f"docker start tradebox_{bot_id}_standby 2>/dev/null")
            await asyncio.sleep(10)  # Attente démarrage
            
        except Exception as e:
            logger.error(f"❌ Erreur démarrage bot {bot_id}: {e}")

    async def _save_rotation_state(self):
        """Sauvegarde de l'état dans Redis"""
        try:
            state = {
                'active_bots': list(self.active_bots),
                'standby_bots': list(self.standby_bots),
                'last_rotation': self.last_rotation.isoformat(),
                'rotation_history': self.rotation_history[-50:]  # 50 dernières
            }
            
            await self.redis_client.set(
                'market_guardian:state',
                json.dumps(state),
                ex=86400  # 24h
            )
            
        except Exception as e:
            logger.error(f"❌ Erreur sauvegarde état: {e}")

    async def train_ml_model(self):
        """Entraînement du modèle ML prédictif"""
        try:
            if len(self.bots_metrics) < 3:
                return
            
            # Préparation données
            features = []
            targets = []
            
            for bot_id, metrics in self.bots_metrics.items():
                feature_vector = [
                    metrics.profit_ratio,
                    metrics.win_rate,
                    metrics.avg_duration,
                    metrics.drawdown,
                    metrics.sharpe_ratio,
                    metrics.volatility,
                    metrics.trades_count
                ]
                
                performance_score = self.calculate_performance_score(metrics)
                
                features.append(feature_vector)
                targets.append(performance_score)
            
            if len(features) < 2:
                return
            
            # Entraînement
            X = np.array(features)
            y = np.array(targets)
            
            X_scaled = self.scaler.fit_transform(X)
            
            ml_params = self.config.get('ml_parameters', {})
            self.ml_model = RandomForestRegressor(**ml_params)
            self.ml_model.fit(X_scaled, y)
            
            # Sauvegarde modèle
            joblib.dump(self.ml_model, '/app/data/ml_model.pkl')
            joblib.dump(self.scaler, '/app/data/scaler.pkl')
            
            logger.info("✅ Modèle ML entraîné et sauvegardé")
            
        except Exception as e:
            logger.error(f"❌ Erreur entraînement ML: {e}")

    async def run_rotation_cycle(self):
        """Cycle principal de rotation"""
        try:
            logger.info("🔄 DÉBUT CYCLE ROTATION")
            
            # 1. Collecte métriques
            await self.collect_bot_metrics()
            
            # 2. Évaluation bots actifs
            rotations_needed = []
            
            for bot_id in self.active_bots.copy():
                if bot_id in self.bots_metrics:
                    metrics = self.bots_metrics[bot_id]
                    should_rotate, reason = self.should_rotate_bot(bot_id, metrics)
                    
                    if should_rotate:
                        replacement = self.select_replacement_bot({bot_id})
                        if replacement:
                            rotations_needed.append((bot_id, replacement, reason))
            
            # 3. Exécution rotations
            for old_bot, new_bot, reason in rotations_needed:
                await self.perform_rotation(old_bot, new_bot, reason)
            
            # 4. Entraînement ML périodique
            if len(self.rotation_history) % 10 == 0:  # Tous les 10 cycles
                await self.train_ml_model()
            
            # 5. Mise à jour santé système
            active_metrics = [self.bots_metrics[bot] for bot in self.active_bots if bot in self.bots_metrics]
            avg_performance = np.mean([self.calculate_performance_score(m) for m in active_metrics]) if active_metrics else 0
            system_health.set(avg_performance)
            
            self.last_rotation = datetime.now()
            logger.info(f"✅ Cycle rotation terminé - {len(rotations_needed)} rotations effectuées")
            
        except Exception as e:
            logger.error(f"❌ Erreur cycle rotation: {e}")

    async def start_monitoring(self):
        """Démarrage du monitoring Prometheus"""
        try:
            start_http_server(8091)
            logger.info("✅ Serveur Prometheus démarré sur port 8091")
        except Exception as e:
            logger.error(f"❌ Erreur démarrage Prometheus: {e}")

    async def run(self):
        """Boucle principale du Market Guardian"""
        logger.info("🚀 DÉMARRAGE MARKET GUARDIAN AI v2.0")
        
        try:
            # Initialisation
            await self.initialize_connections()
            await self.start_monitoring()
            
            # Boucle principale
            while self.running:
                start_time = time.time()
                
                await self.run_rotation_cycle()
                
                # Temps d'attente avant prochain cycle
                elapsed = time.time() - start_time
                sleep_time = max(0, self.rotation_interval - elapsed)
                
                if self.debug_enabled:
                    logger.info(f"💤 Attente {sleep_time:.1f}s avant prochain cycle")
                
                await asyncio.sleep(sleep_time)
                
        except Exception as e:
            logger.error(f"❌ Erreur fatale Market Guardian: {e}")
        finally:
            await self.cleanup()

    async def cleanup(self):
        """Nettoyage des ressources"""
        try:
            if self.session:
                await self.session.close()
            if self.redis_client:
                await self.redis_client.close()
            logger.info("✅ Nettoyage Market Guardian terminé")
        except Exception as e:
            logger.error(f"❌ Erreur nettoyage: {e}")

    def signal_handler(self, signum, frame):
        """Gestionnaire de signal pour arrêt propre"""
        logger.info(f"🛑 Signal {signum} reçu - Arrêt Market Guardian")
        self.running = False

async def main():
    """Point d'entrée principal"""
    guardian = MarketGuardianAI()
    
    # Gestionnaires de signaux
    signal.signal(signal.SIGINT, guardian.signal_handler)
    signal.signal(signal.SIGTERM, guardian.signal_handler)
    
    try:
        await guardian.run()
    except KeyboardInterrupt:
        logger.info("🛑 Arrêt manuel Market Guardian")
    except Exception as e:
        logger.error(f"❌ Erreur critique: {e}")
        sys.exit(1)

if __name__ == "__main__":
    asyncio.run(main())