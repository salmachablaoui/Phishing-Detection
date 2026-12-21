"""Point d'entree de l'API PhishGuard."""
import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.routes import predict
from app.services.predictor import Predictor

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
logger = logging.getLogger("phishguard")


@asynccontextmanager
async def lifespan(app: FastAPI):
    predictor = Predictor(settings.model_path, settings.feature_names_path, settings.threshold)
    try:
        predictor.load()  # chargement UNE seule fois au demarrage
    except Exception:
        logger.exception("Echec du chargement du modele")
    app.state.predictor = predictor
    yield


app = FastAPI(
    title="PhishGuard API",
    description="Detection d'URL malveillantes par un MLP (analyse de la chaine, l'URL n'est jamais visitee).",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins_list,
    allow_methods=["GET", "POST"],
    allow_headers=["*"],
)

app.include_router(predict.router)


@app.get("/")
def root():
    return {"message": "Bienvenue sur l'API PhishGuard", "docs": "/docs"}


@app.get("/health")
def health():
    loaded = app.state.predictor.is_loaded
    return {"status": "ok" if loaded else "degraded", "model_loaded": loaded}