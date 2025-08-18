#!/usr/bin/env python3
"""
TradBox v2.0 - Webhook Receiver
==============================

Récepteur de signaux externes (ARIMA, etc.)
"""

import asyncio
import json
import logging
from datetime import datetime
from fastapi import FastAPI, HTTPException, Request
import uvicorn

# Configuration logger
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="TradBox Webhook Receiver")

@app.get("/health")
async def health_check():
    """Health check endpoint"""
    return {"status": "ok", "service": "TradBox Webhook Receiver"}

@app.post("/webhook/signal")
async def receive_signal(request: Request):
    """Réception d'un signal de trading"""
    try:
        data = await request.json()
        
        logger.info(f"Signal reçu: {data}")
        
        # TODO: Validation et traitement du signal
        
        return {
            "success": True,
            "message": "Signal traité",
            "timestamp": datetime.now().isoformat()
        }
        
    except Exception as e:
        logger.error(f"Erreur traitement signal: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/webhook/test")
async def test_webhook():
    """Test du webhook"""
    return {
        "success": True,
        "message": "Webhook fonctionnel",
        "timestamp": datetime.now().isoformat()
    }

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8090)