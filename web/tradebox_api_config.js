/**
 * TradBox API Configuration v2.0
 * =============================
 * 
 * Configuration centrale pour l'interface mobile Tesla-style
 * Gestion des appels API, WebSocket et authentification
 * 
 * Auteur: dlareg97x
 * Version: 2.0 Enterprise Grade
 * Date: 2025-01-XX
 */

// ═══ CONFIGURATION API ═══
const API_CONFIG = {
    // URLs de base
    BASE_URL: window.location.origin,
    API_BASE: '/api/v1',
    WS_BASE: '/api/ws',
    
    // Endpoints principaux
    ENDPOINTS: {
        // Authentification
        LOGIN: '/auth/login',
        LOGOUT: '/auth/logout',
        REFRESH_TOKEN: '/auth/refresh',
        
        // Bots
        BOTS_STATUS: '/bots/status',
        BOT_DETAILS: '/bots/{id}',
        BOT_START: '/bots/{id}/start',
        BOT_STOP: '/bots/{id}/stop',
        BOT_PAUSE: '/bots/{id}/pause',
        BOT_ACTIVATE: '/bots/{id}/activate',
        
        // Market Guardian
        GUARDIAN_STATUS: '/guardian/status',
        GUARDIAN_METRICS: '/guardian/metrics',
        GUARDIAN_HISTORY: '/guardian/history',
        FORCE_ROTATION: '/guardian/rotate',
        
        // Configuration
        CONFIG_GET: '/config',
        CONFIG_SET: '/config',
        CONFIG_EXCHANGES: '/config/exchanges',
        CONFIG_STRATEGIES: '/config/strategies',
        
        // Monitoring
        SYSTEM_METRICS: '/monitoring/system',
        PERFORMANCE_METRICS: '/monitoring/performance',
        ALERTS: '/monitoring/alerts',
        
        // Trading
        TRADES_HISTORY: '/trades/history',
        TRADES_ACTIVE: '/trades/active',
        TRADES_CLOSE: '/trades/{id}/close',
        
        // Urgence
        EMERGENCY_STOP_ALL: '/emergency/stop_all',
        EMERGENCY_CLOSE_POSITIONS: '/emergency/close_positions',
        EMERGENCY_PAUSE_ENTRIES: '/emergency/pause_new_entries',
        
        // Webhooks
        WEBHOOK_TEST: '/webhook/test',
        WEBHOOK_HISTORY: '/webhook/history'
    },
    
    // Configuration par défaut
    DEFAULTS: {
        TIMEOUT: 30000,
        RETRY_ATTEMPTS: 3,
        RETRY_DELAY: 1000,
        WS_RECONNECT_DELAY: 5000,
        DATA_REFRESH_INTERVAL: 30000
    }
};

// ═══ GESTIONNAIRE D'AUTHENTIFICATION ═══
class AuthManager {
    constructor() {
        this.token = localStorage.getItem('tradebox_token');
        this.refreshToken = localStorage.getItem('tradebox_refresh_token');
        this.isAuthenticated = !!this.token;
    }
    
    async login(username, password) {
        try {
            const response = await this.makeRequest(API_CONFIG.ENDPOINTS.LOGIN, {
                method: 'POST',
                body: JSON.stringify({ username, password })
            });
            
            if (response.success) {
                this.token = response.token;
                this.refreshToken = response.refresh_token;
                this.isAuthenticated = true;
                
                localStorage.setItem('tradebox_token', this.token);
                localStorage.setItem('tradebox_refresh_token', this.refreshToken);
                
                return { success: true };
            }
            
            return { success: false, error: response.error };
            
        } catch (error) {
            console.error('❌ Erreur de connexion:', error);
            return { success: false, error: 'Erreur de connexion' };
        }
    }
    
    async logout() {
        try {
            await this.makeRequest(API_CONFIG.ENDPOINTS.LOGOUT, {
                method: 'POST'
            });
        } catch (error) {
            console.error('❌ Erreur déconnexion:', error);
        } finally {
            this.token = null;
            this.refreshToken = null;
            this.isAuthenticated = false;
            
            localStorage.removeItem('tradebox_token');
            localStorage.removeItem('tradebox_refresh_token');
        }
    }
    
    async refreshTokenIfNeeded() {
        if (!this.refreshToken) return false;
        
        try {
            const response = await this.makeRequest(API_CONFIG.ENDPOINTS.REFRESH_TOKEN, {
                method: 'POST',
                body: JSON.stringify({ refresh_token: this.refreshToken })
            });
            
            if (response.success) {
                this.token = response.token;
                localStorage.setItem('tradebox_token', this.token);
                return true;
            }
            
            return false;
            
        } catch (error) {
            console.error('❌ Erreur refresh token:', error);
            return false;
        }
    }
    
    getAuthHeaders() {
        if (!this.token) return {};
        
        return {
            'Authorization': `Bearer ${this.token}`
        };
    }
    
    async makeRequest(endpoint, options = {}) {
        const url = `${API_CONFIG.BASE_URL}${API_CONFIG.API_BASE}${endpoint}`;
        
        const defaultOptions = {
            headers: {
                'Content-Type': 'application/json',
                ...this.getAuthHeaders(),
                ...options.headers
            }
        };
        
        const requestOptions = { ...defaultOptions, ...options };
        
        const response = await fetch(url, requestOptions);
        
        if (response.status === 401 && this.refreshToken) {
            const refreshed = await this.refreshTokenIfNeeded();
            if (refreshed) {
                // Retry avec nouveau token
                requestOptions.headers = {
                    ...requestOptions.headers,
                    ...this.getAuthHeaders()
                };
                return await fetch(url, requestOptions).then(r => r.json());
            }
        }
        
        return await response.json();
    }
}

// ═══ GESTIONNAIRE API ═══
class APIManager {
    constructor() {
        this.auth = new AuthManager();
        this.cache = new Map();
        this.retryQueue = [];
    }
    
    // ═══ MÉTHODES GÉNÉRIQUES ═══
    async get(endpoint, options = {}) {
        return await this._makeRequest('GET', endpoint, null, options);
    }
    
    async post(endpoint, data, options = {}) {
        return await this._makeRequest('POST', endpoint, data, options);
    }
    
    async put(endpoint, data, options = {}) {
        return await this._makeRequest('PUT', endpoint, data, options);
    }
    
    async delete(endpoint, options = {}) {
        return await this._makeRequest('DELETE', endpoint, null, options);
    }
    
    async _makeRequest(method, endpoint, data, options = {}) {
        const cacheKey = `${method}:${endpoint}`;
        
        // Vérification cache
        if (method === 'GET' && options.cache && this.cache.has(cacheKey)) {
            const cached = this.cache.get(cacheKey);
            if (Date.now() - cached.timestamp < (options.cacheTime || 30000)) {
                return cached.data;
            }
        }
        
        try {
            const requestOptions = {
                method,
                ...options
            };
            
            if (data) {
                requestOptions.body = JSON.stringify(data);
            }
            
            const response = await this.auth.makeRequest(endpoint, requestOptions);
            
            // Mise en cache si GET
            if (method === 'GET' && options.cache) {
                this.cache.set(cacheKey, {
                    data: response,
                    timestamp: Date.now()
                });
            }
            
            return response;
            
        } catch (error) {
            console.error(`❌ Erreur API ${method} ${endpoint}:`, error);
            
            // Retry logic
            if (options.retry !== false && this.retryQueue.length < 10) {
                this.retryQueue.push({ method, endpoint, data, options, attempts: 0 });
                this._processRetryQueue();
            }
            
            throw error;
        }
    }
    
    async _processRetryQueue() {
        if (this.retryQueue.length === 0) return;
        
        const request = this.retryQueue.shift();
        request.attempts++;
        
        if (request.attempts <= API_CONFIG.DEFAULTS.RETRY_ATTEMPTS) {
            setTimeout(async () => {
                try {
                    await this._makeRequest(
                        request.method,
                        request.endpoint,
                        request.data,
                        { ...request.options, retry: false }
                    );
                } catch (error) {
                    if (request.attempts < API_CONFIG.DEFAULTS.RETRY_ATTEMPTS) {
                        this.retryQueue.push(request);
                    }
                }
                
                this._processRetryQueue();
            }, API_CONFIG.DEFAULTS.RETRY_DELAY * request.attempts);
        }
    }
    
    // ═══ MÉTHODES BOTS ═══
    async getBotsStatus() {
        return await this.get(API_CONFIG.ENDPOINTS.BOTS_STATUS, { cache: true, cacheTime: 5000 });
    }
    
    async getBotDetails(botId) {
        const endpoint = API_CONFIG.ENDPOINTS.BOT_DETAILS.replace('{id}', botId);
        return await this.get(endpoint);
    }
    
    async startBot(botId) {
        const endpoint = API_CONFIG.ENDPOINTS.BOT_START.replace('{id}', botId);
        return await this.post(endpoint);
    }
    
    async stopBot(botId) {
        const endpoint = API_CONFIG.ENDPOINTS.BOT_STOP.replace('{id}', botId);
        return await this.post(endpoint);
    }
    
    async pauseBot(botId) {
        const endpoint = API_CONFIG.ENDPOINTS.BOT_PAUSE.replace('{id}', botId);
        return await this.post(endpoint);
    }
    
    async activateBot(botId) {
        const endpoint = API_CONFIG.ENDPOINTS.BOT_ACTIVATE.replace('{id}', botId);
        return await this.post(endpoint);
    }
    
    // ═══ MÉTHODES MARKET GUARDIAN ═══
    async getGuardianStatus() {
        return await this.get(API_CONFIG.ENDPOINTS.GUARDIAN_STATUS, { cache: true });
    }
    
    async getGuardianMetrics() {
        return await this.get(API_CONFIG.ENDPOINTS.GUARDIAN_METRICS);
    }
    
    async getGuardianHistory() {
        return await this.get(API_CONFIG.ENDPOINTS.GUARDIAN_HISTORY);
    }
    
    async forceRotation(botId, replacementId, reason) {
        return await this.post(API_CONFIG.ENDPOINTS.FORCE_ROTATION, {
            bot_id: botId,
            replacement_id: replacementId,
            reason: reason
        });
    }
    
    // ═══ MÉTHODES CONFIGURATION ═══
    async getConfig() {
        return await this.get(API_CONFIG.ENDPOINTS.CONFIG_GET);
    }
    
    async setConfig(config) {
        return await this.post(API_CONFIG.ENDPOINTS.CONFIG_SET, config);
    }
    
    async getExchanges() {
        return await this.get(API_CONFIG.ENDPOINTS.CONFIG_EXCHANGES, { cache: true, cacheTime: 300000 });
    }
    
    async getStrategies() {
        return await this.get(API_CONFIG.ENDPOINTS.CONFIG_STRATEGIES, { cache: true, cacheTime: 300000 });
    }
    
    // ═══ MÉTHODES MONITORING ═══
    async getSystemMetrics() {
        return await this.get(API_CONFIG.ENDPOINTS.SYSTEM_METRICS);
    }
    
    async getPerformanceMetrics(period = '24h') {
        return await this.get(`${API_CONFIG.ENDPOINTS.PERFORMANCE_METRICS}?period=${period}`);
    }
    
    async getAlerts() {
        return await this.get(API_CONFIG.ENDPOINTS.ALERTS);
    }
    
    // ═══ MÉTHODES TRADING ═══
    async getTradesHistory(limit = 100) {
        return await this.get(`${API_CONFIG.ENDPOINTS.TRADES_HISTORY}?limit=${limit}`);
    }
    
    async getActiveTrades() {
        return await this.get(API_CONFIG.ENDPOINTS.TRADES_ACTIVE);
    }
    
    async closeTrade(tradeId) {
        const endpoint = API_CONFIG.ENDPOINTS.TRADES_CLOSE.replace('{id}', tradeId);
        return await this.post(endpoint);
    }
    
    // ═══ MÉTHODES URGENCE ═══
    async emergencyStopAll() {
        return await this.post(API_CONFIG.ENDPOINTS.EMERGENCY_STOP_ALL);
    }
    
    async emergencyClosePositions() {
        return await this.post(API_CONFIG.ENDPOINTS.EMERGENCY_CLOSE_POSITIONS);
    }
    
    async emergencyPauseEntries() {
        return await this.post(API_CONFIG.ENDPOINTS.EMERGENCY_PAUSE_ENTRIES);
    }
    
    // ═══ MÉTHODES WEBHOOKS ═══
    async testWebhook(payload) {
        return await this.post(API_CONFIG.ENDPOINTS.WEBHOOK_TEST, payload);
    }
    
    async getWebhookHistory() {
        return await this.get(API_CONFIG.ENDPOINTS.WEBHOOK_HISTORY);
    }
    
    // ═══ UTILITAIRES ═══
    clearCache() {
        this.cache.clear();
    }
    
    getCacheStats() {
        return {
            size: this.cache.size,
            keys: Array.from(this.cache.keys())
        };
    }
}

// ═══ GESTIONNAIRE WEBSOCKET ═══
class WebSocketManager {
    constructor() {
        this.ws = null;
        this.isConnected = false;
        this.reconnectAttempts = 0;
        this.maxReconnectAttempts = 10;
        this.reconnectDelay = API_CONFIG.DEFAULTS.WS_RECONNECT_DELAY;
        this.messageHandlers = new Map();
        this.heartbeatInterval = null;
    }
    
    connect() {
        const wsUrl = `${window.location.protocol === 'https:' ? 'wss:' : 'ws:'}//${window.location.host}${API_CONFIG.WS_BASE}`;
        
        try {
            this.ws = new WebSocket(wsUrl);
            
            this.ws.onopen = () => {
                console.log('✅ WebSocket connecté');
                this.isConnected = true;
                this.reconnectAttempts = 0;
                this.startHeartbeat();
                this.emit('connected');
            };
            
            this.ws.onmessage = (event) => {
                try {
                    const data = JSON.parse(event.data);
                    this.handleMessage(data);
                } catch (error) {
                    console.error('❌ Erreur parsing message WebSocket:', error);
                }
            };
            
            this.ws.onclose = () => {
                console.log('❌ WebSocket déconnecté');
                this.isConnected = false;
                this.stopHeartbeat();
                this.emit('disconnected');
                this.attemptReconnect();
            };
            
            this.ws.onerror = (error) => {
                console.error('❌ Erreur WebSocket:', error);
                this.emit('error', error);
            };
            
        } catch (error) {
            console.error('❌ Erreur connexion WebSocket:', error);
            this.attemptReconnect();
        }
    }
    
    disconnect() {
        this.maxReconnectAttempts = 0;
        this.stopHeartbeat();
        
        if (this.ws) {
            this.ws.close();
        }
    }
    
    send(data) {
        if (this.isConnected && this.ws) {
            this.ws.send(JSON.stringify(data));
            return true;
        }
        return false;
    }
    
    handleMessage(data) {
        const { type, ...payload } = data;
        
        if (this.messageHandlers.has(type)) {
            this.messageHandlers.get(type)(payload);
        }
        
        // Handlers globaux
        this.emit('message', data);
        this.emit(type, payload);
    }
    
    on(event, handler) {
        if (!this.messageHandlers.has(event)) {
            this.messageHandlers.set(event, []);
        }
        this.messageHandlers.get(event).push(handler);
    }
    
    off(event, handler) {
        if (this.messageHandlers.has(event)) {
            const handlers = this.messageHandlers.get(event);
            const index = handlers.indexOf(handler);
            if (index > -1) {
                handlers.splice(index, 1);
            }
        }
    }
    
    emit(event, data) {
        if (this.messageHandlers.has(event)) {
            this.messageHandlers.get(event).forEach(handler => {
                try {
                    if (Array.isArray(handler)) {
                        handler.forEach(h => h(data));
                    } else {
                        handler(data);
                    }
                } catch (error) {
                    console.error(`❌ Erreur handler ${event}:`, error);
                }
            });
        }
    }
    
    attemptReconnect() {
        if (this.reconnectAttempts < this.maxReconnectAttempts) {
            this.reconnectAttempts++;
            console.log(`🔄 Tentative de reconnexion ${this.reconnectAttempts}/${this.maxReconnectAttempts}`);
            
            setTimeout(() => {
                this.connect();
            }, this.reconnectDelay * this.reconnectAttempts);
        } else {
            console.error('❌ Nombre maximum de tentatives de reconnexion atteint');
            this.emit('max_reconnect_attempts');
        }
    }
    
    startHeartbeat() {
        this.heartbeatInterval = setInterval(() => {
            if (this.isConnected) {
                this.send({ type: 'ping' });
            }
        }, 30000);
    }
    
    stopHeartbeat() {
        if (this.heartbeatInterval) {
            clearInterval(this.heartbeatInterval);
            this.heartbeatInterval = null;
        }
    }
}

// ═══ GESTIONNAIRE DE NOTIFICATIONS ═══
class NotificationManager {
    constructor() {
        this.notifications = [];
        this.maxNotifications = 50;
        this.requestPermission();
    }
    
    async requestPermission() {
        if ('Notification' in window) {
            const permission = await Notification.requestPermission();
            console.log('📱 Permission notifications:', permission);
        }
    }
    
    show(title, message, type = 'info', options = {}) {
        const notification = {
            id: Date.now(),
            title,
            message,
            type,
            timestamp: new Date(),
            read: false,
            ...options
        };
        
        this.notifications.unshift(notification);
        
        // Limite des notifications
        if (this.notifications.length > this.maxNotifications) {
            this.notifications = this.notifications.slice(0, this.maxNotifications);
        }
        
        // Notification système si autorisée
        if (Notification.permission === 'granted' && options.system !== false) {
            new Notification(title, {
                body: message,
                icon: '/favicon.ico',
                tag: `tradebox-${type}`,
                ...options
            });
        }
        
        // Notification dans l'interface
        this.showToast(notification);
        
        return notification.id;
    }
    
    showToast(notification) {
        const toast = document.createElement('div');
        toast.className = `notification-toast notification-${notification.type}`;
        toast.style.cssText = `
            position: fixed;
            top: 20px;
            right: 20px;
            max-width: 400px;
            padding: 16px;
            background: var(--glass-bg);
            backdrop-filter: blur(20px);
            border: 1px solid var(--glass-border);
            border-radius: var(--border-radius);
            color: var(--text-primary);
            z-index: 3000;
            transform: translateX(100%);
            transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
            box-shadow: var(--shadow-soft);
        `;
        
        const typeIcons = {
            success: 'fa-check-circle',
            error: 'fa-exclamation-circle',
            warning: 'fa-exclamation-triangle',
            info: 'fa-info-circle'
        };
        
        toast.innerHTML = `
            <div style="display: flex; align-items: flex-start; gap: 12px;">
                <i class="fas ${typeIcons[notification.type] || 'fa-info-circle'}" 
                   style="color: var(--accent-${notification.type === 'error' ? 'red' : notification.type === 'success' ? 'green' : notification.type === 'warning' ? 'orange' : 'blue'}); margin-top: 2px;"></i>
                <div style="flex: 1;">
                    <div style="font-weight: 600; margin-bottom: 4px;">${notification.title}</div>
                    <div style="font-size: 14px; opacity: 0.9;">${notification.message}</div>
                </div>
                <button onclick="this.parentElement.parentElement.remove()" 
                        style="background: none; border: none; color: var(--text-muted); cursor: pointer; padding: 4px;">
                    <i class="fas fa-times"></i>
                </button>
            </div>
        `;
        
        document.body.appendChild(toast);
        
        // Animation d'entrée
        setTimeout(() => {
            toast.style.transform = 'translateX(0)';
        }, 100);
        
        // Suppression automatique
        setTimeout(() => {
            toast.style.transform = 'translateX(100%)';
            setTimeout(() => toast.remove(), 300);
        }, notification.duration || 5000);
    }
    
    markAsRead(id) {
        const notification = this.notifications.find(n => n.id === id);
        if (notification) {
            notification.read = true;
        }
    }
    
    getUnreadCount() {
        return this.notifications.filter(n => !n.read).length;
    }
    
    getAll() {
        return this.notifications;
    }
    
    clear() {
        this.notifications = [];
    }
}

// ═══ GESTIONNAIRE PRINCIPAL ═══
class TradBoxAPI {
    constructor() {
        this.api = new APIManager();
        this.ws = new WebSocketManager();
        this.notifications = new NotificationManager();
        this.isOnline = navigator.onLine;
        
        this.setupEventListeners();
        this.init();
    }
    
    async init() {
        console.log('🚀 Initialisation TradBox API v2.0');
        
        // Vérification de la connexion
        if (this.isOnline) {
            this.ws.connect();
        }
        
        // Setup WebSocket handlers
        this.setupWebSocketHandlers();
    }
    
    setupEventListeners() {
        // Statut réseau
        window.addEventListener('online', () => {
            this.isOnline = true;
            console.log('🌐 Connexion rétablie');
            this.ws.connect();
            this.notifications.show('Connexion', 'Connexion internet rétablie', 'success');
        });
        
        window.addEventListener('offline', () => {
            this.isOnline = false;
            console.log('❌ Connexion perdue');
            this.notifications.show('Connexion', 'Connexion internet perdue', 'warning');
        });
        
        // Visibilité de la page
        document.addEventListener('visibilitychange', () => {
            if (!document.hidden && this.isOnline) {
                // Page redevient visible, rafraîchir les données
                this.refreshData();
            }
        });
    }
    
    setupWebSocketHandlers() {
        // Gestion des messages WebSocket
        this.ws.on('bot_update', (data) => {
            window.dispatchEvent(new CustomEvent('tradebox:bot_update', { detail: data }));
        });
        
        this.ws.on('system_alert', (data) => {
            this.notifications.show(
                'Alerte Système',
                data.message,
                data.level || 'warning',
                { system: true }
            );
        });
        
        this.ws.on('rotation_event', (data) => {
            this.notifications.show(
                'Rotation Bot',
                `${data.old_bot} → ${data.new_bot}: ${data.reason}`,
                'info'
            );
        });
        
        this.ws.on('trade_update', (data) => {
            window.dispatchEvent(new CustomEvent('tradebox:trade_update', { detail: data }));
        });
        
        this.ws.on('performance_update', (data) => {
            window.dispatchEvent(new CustomEvent('tradebox:performance_update', { detail: data }));
        });
        
        this.ws.on('connected', () => {
            console.log('✅ WebSocket connecté');
        });
        
        this.ws.on('disconnected', () => {
            console.log('❌ WebSocket déconnecté');
        });
    }
    
    async refreshData() {
        try {
            // Vider le cache pour forcer la mise à jour
            this.api.clearCache();
            
            // Déclencher l'événement de rafraîchissement
            window.dispatchEvent(new CustomEvent('tradebox:refresh_data'));
            
        } catch (error) {
            console.error('❌ Erreur rafraîchissement:', error);
        }
    }
    
    // ═══ MÉTHODES PUBLIQUES ═══
    getBots() {
        return this.api.getBotsStatus();
    }
    
    getBot(id) {
        return this.api.getBotDetails(id);
    }
    
    startBot(id) {
        return this.api.startBot(id);
    }
    
    stopBot(id) {
        return this.api.stopBot(id);
    }
    
    pauseBot(id) {
        return this.api.pauseBot(id);
    }
    
    activateBot(id) {
        return this.api.activateBot(id);
    }
    
    getGuardianStatus() {
        return this.api.getGuardianStatus();
    }
    
    getSystemMetrics() {
        return this.api.getSystemMetrics();
    }
    
    getConfig() {
        return this.api.getConfig();
    }
    
    setConfig(config) {
        return this.api.setConfig(config);
    }
    
    emergencyStopAll() {
        return this.api.emergencyStopAll();
    }
    
    emergencyClosePositions() {
        return this.api.emergencyClosePositions();
    }
    
    emergencyPauseEntries() {
        return this.api.emergencyPauseEntries();
    }
    
    // Authentification
    login(username, password) {
        return this.api.auth.login(username, password);
    }
    
    logout() {
        return this.api.auth.logout();
    }
    
    isAuthenticated() {
        return this.api.auth.isAuthenticated;
    }
    
    // WebSocket
    sendWebSocketMessage(type, data) {
        return this.ws.send({ type, ...data });
    }
    
    onWebSocketMessage(type, handler) {
        this.ws.on(type, handler);
    }
    
    // Notifications
    showNotification(title, message, type, options) {
        return this.notifications.show(title, message, type, options);
    }
    
    getNotifications() {
        return this.notifications.getAll();
    }
    
    getUnreadNotificationsCount() {
        return this.notifications.getUnreadCount();
    }
}

// ═══ INSTANCE GLOBALE ═══
window.TradBoxAPI = new TradBoxAPI();

// ═══ EXPORTS POUR MODULES ═══
if (typeof module !== 'undefined' && module.exports) {
    module.exports = {
        TradBoxAPI,
        APIManager,
        WebSocketManager,
        NotificationManager,
        AuthManager,
        API_CONFIG
    };
}

console.log('✅ TradBox API Configuration chargée');