# 👤 TradBox v2.0 - Manuel Utilisateur

Guide d'utilisation quotidienne pour traders utilisant TradBox v2.0.

## 🚀 Démarrage Rapide

### Premier Accès

1. **Connectez-vous à votre TradBox**
   - URL: `https://itradebox.duckdns.org`
   - Identifiants fournis par votre administrateur

2. **Interface d'accueil**
   - Dashboard principal avec métriques globales
   - Navigation intuitive 6 onglets
   - Status système en temps réel

## 📱 Interface Tesla-Style

### 🏠 Dashboard Principal

**Vue d'ensemble de vos performances:**
- **Profit Total**: Gains/pertes cumulés en temps réel
- **Win Rate**: Pourcentage de trades gagnants
- **Bots Actifs**: Nombre de bots en fonctionnement
- **Drawdown Max**: Perte maximale par rapport au pic

**Graphiques temps réel:**
- Courbe de performance globale
- Évolution du capital
- Distribution des gains/pertes

### 🤖 Gestion des Bots

**Bots Actifs (3 maximum):**
- **Bot 1**: Trading BTC, ETH, ADA, SOL, XRP
- **Bot 2**: Trading LTC, DOGE, TRX, ENA, ONDO  
- **Bot 3**: Trading SUI, RENDER, PENDLE, BCH, NEAR, LINK

**Bots Standby (3 en réserve):**
- Prêts à remplacer les bots sous-performants
- Rotation automatique par le Market Guardian
- Activation manuelle possible

**Métriques par bot:**
- **Profit**: Gain/perte en pourcentage
- **Win Rate**: Pourcentage de réussite
- **Trades**: Nombre de transactions
- **Drawdown**: Perte maximale temporaire

**Actions disponibles:**
- ▶️ **Démarrer**: Activer un bot en standby
- ⏸️ **Pause**: Suspendre temporairement
- 🔄 **Rotation**: Remplacer par un bot standby
- 👁️ **Détails**: Voir historique complet

### 📊 Stratégies de Trading

**DCA ARIMA v3 Pro (Stratégie principale):**
- **Technique**: Dollar Cost Averaging + analyse ARIMA
- **Timeframe**: 15 minutes (optimisé)
- **ROI Target**: 4% immédiat, dégradé dans le temps
- **Stop Loss**: -15% à -25% (adaptatif)
- **Take Profit**: Trailing stop intelligent

**Paramètres automatiques:**
- **Protection drawdown**: Arrêt si perte > 15%
- **Cooldown**: Pause après stop loss
- **DCA**: Moyennage à la baisse contrôlé
- **Gestion risque**: Taille de position adaptative

### 📈 Monitoring en Temps Réel

**Métriques système:**
- **CPU**: Utilisation processeur Raspberry Pi
- **RAM**: Mémoire disponible (8GB total)
- **Température**: Monitoring thermique
- **Réseau**: Connexion et latence

**Accès Grafana:**
- Cliquer sur "Ouvrir Grafana"
- Dashboards professionnels détaillés
- Métriques avancées et historiques

### 🚨 Contrôles d'Urgence

**⚠️ Utilisez avec précaution - Actions irréversibles!**

**🛑 Arrêt d'urgence total:**
- Stoppe immédiatement tous les bots
- Aucun nouveau trade ouvert
- Positions existantes conservées

**❌ Fermeture toutes positions:**
- Ferme immédiatement tous les trades ouverts
- Vente au prix marché
- Réalise gains/pertes instantanément

**⏸️ Pause nouvelles entrées:**
- Empêche l'ouverture de nouveaux trades
- Positions existantes continuent
- Mesure de protection temporaire

### ⚙️ Configuration

**APIs Exchange:**
- **Exchange**: Binance (recommandé)
- **Clé API**: Votre clé publique
- **Secret API**: Votre clé privée
- **Capital**: Montant à trader en USDC

**Paramètres de risque:**
- **Faible**: Max 3% par trade
- **Moyen**: Max 5% par trade  
- **Élevé**: Max 10% par trade

## 💡 Utilisation Quotidienne

### Routine Matinale (5 minutes)

1. **Vérification Dashboard**
   - Performance nocturne
   - Nouveaux trades
   - Alertes éventuelles

2. **Status des Bots**
   - Tous actifs et opérationnels?
   - Performances individuelles
   - Rotations automatiques

3. **Monitoring Système**
   - Connectivité OK
   - Pas d'alertes critiques
   - Température normale

### Surveillance Active

**Notifications automatiques:**
- **Telegram/Discord**: Alertes importantes
- **Email**: Situations d'urgence
- **Interface**: Notifications temps réel

**Seuils d'alerte:**
- **Profit exceptionnel**: +10% en 24h
- **Perte inquiétante**: -5% en 24h
- **Problème technique**: Bot déconnecté
- **Urgence système**: Température excessive

### Gestion des Trades

**Trades automatiques:**
- Ouverture selon signaux ARIMA
- Gestion stop loss/take profit
- DCA si nécessaire
- Fermeture optimisée

**Interventions manuelles:**
- **Déconseillées** en fonctionnement normal
- **Urgence uniquement**: Utiliser contrôles d'urgence
- **Modifications**: Via configuration seulement

## 📊 Comprendre les Métriques

### Profit/Perte
- **Vert (+)**: Trade/période gagnante
- **Rouge (-)**: Trade/période perdante
- **Pourcentage**: Par rapport au capital investi

### Win Rate
- **> 60%**: Excellente performance
- **50-60%**: Performance correcte
- **< 50%**: À surveiller de près

### Drawdown
- **< 5%**: Risque très faible
- **5-10%**: Risque modéré
- **10-15%**: Risque élevé (limite système)
- **> 15%**: Arrêt automatique

### Sharpe Ratio
- **> 2.0**: Excellente stratégie
- **1.0-2.0**: Bonne stratégie
- **< 1.0**: Stratégie à revoir

## 🔔 Gestion des Alertes

### Types d'Alertes

**🟢 Informatives:**
- Nouveau trade ouvert
- Profit réalisé
- Rotation bot effectuée

**🟡 Attention:**
- Drawdown inhabituel
- Baisse performance
- Problème connectivité mineur

**🔴 Critiques:**
- Stop loss activé
- Limite drawdown atteinte
- Problème système majeur

### Configuration Notifications

1. **Telegram Bot:**
   - Obtenir token auprès de @BotFather
   - Configurer dans l'interface
   - Test de fonctionnement

2. **Discord Webhook:**
   - Créer webhook sur votre serveur
   - Coller URL dans configuration
   - Choisir types d'alertes

3. **Email SMTP:**
   - Configurer serveur email
   - Définir destinataires
   - Urgences uniquement recommandé

## 🛡️ Bonnes Pratiques

### Sécurité

**🔒 Protection des accès:**
- Ne jamais partager identifiants interface
- Changer mots de passe régulièrement
- Accéder uniquement via HTTPS

**🔑 Clés API:**
- Utiliser clés avec permissions limitées
- Trading seulement (pas withdrawal)
- Surveillance activité exchange

**🌐 Accès distant:**
- Éviter WiFi publics
- Utiliser VPN si nécessaire
- Déconnexion après usage

### Performance

**📈 Optimisation profits:**
- Laisser le système travailler
- Éviter interventions manuelles
- Surveiller sans micro-management
- Patience pour résultats long terme

**📉 Gestion pertes:**
- Respecter les stop loss
- Ne pas désactiver protections
- Analyser causes avant modification
- Diversification automatique par bots

**🔄 Market Guardian:**
- Faire confiance à la rotation automatique
- Analyser historique des rotations
- Signaler anomalies persistantes

## 🆘 Que Faire Si...

### ❌ Interface Inaccessible
1. Vérifier connexion internet
2. Essayer depuis autre device/réseau
3. Vérifier https://itradebox.duckdns.org/health
4. Contacter administrateur si problème persiste

### 📉 Performances Dégradées
1. Vérifier conditions de marché générales
2. Analyser métriques individuelles des bots
3. Consulter historique des rotations
4. Attendre stabilisation (24-48h)
5. Contacter support si persistant

### 🚨 Alerte Critique
1. **NE PAS PANIQUER**
2. Lire message d'alerte attentivement
3. Vérifier dashboard pour contexte
4. Utiliser contrôles d'urgence si nécessaire
5. Documenter situation
6. Contacter support avec détails

### 🔧 Bot Non Réactif
1. Vérifier status dans interface
2. Regarder dernière activité
3. Attendre rotation automatique
4. Redémarrage manuel si urgent
5. Signaler si récurrent

## 📞 Support et Assistance

### Ressources d'Aide

**📚 Documentation:**
- Manuel complet (ce document)
- Guide administrateur
- Documentation technique

**👥 Communauté:**
- Discord/Telegram communauté
- Forum GitHub Discussions
- Retours d'expérience utilisateurs

**🆘 Support Direct:**
- GitHub Issues pour bugs
- Email support pour urgences
- Chat communauté pour questions

### Informations à Fournir

En cas de problème, préparez:
- **Horodatage** précis du problème
- **Captures d'écran** de l'interface
- **Messages d'erreur** complets
- **Actions précédentes** effectuées
- **Configuration** actuelle

## 🎯 Objectifs et Attentes

### Performance Attendue

**Court terme (1-7 jours):**
- Volatilité normale
- Win rate: 45-75%
- Drawdown: < 10%

**Moyen terme (1-4 semaines):**
- Tendance positive
- Win rate: 55-70%
- Profit cumulé: 5-20%

**Long terme (1-6 mois):**
- Croissance stable
- Win rate: 60-70%
- Profit annualisé: 20-50%

### Rappels Importants

**⚠️ Le trading comporte des risques:**
- Pertes possibles même avec IA
- Diversification recommandée
- Capital à risque uniquement

**🤖 Automatisation avancée:**
- Système conçu pour autonomie
- Interventions manuelles exceptionnelles
- Patience nécessaire pour optimisation

**📈 Vision long terme:**
- Résultats sur plusieurs mois
- Adaptation continue aux marchés
- Performance supérieure au trading manuel

---

**🚀 Profitez de votre TradBox v2.0 et bon trading automatisé!**

*Pour questions ou suggestions d'amélioration de ce manuel, contactez l'équipe support.*