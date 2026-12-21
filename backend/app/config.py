"""Configuration de l'application (variables d'environnement / fichier .env)."""
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

BASE_DIR = Path(__file__).resolve().parent.parent  # dossier backend/


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=BASE_DIR / ".env", extra="ignore")

    model_path: Path = BASE_DIR / "models" / "Malicious_URL_Prediction.keras"
    feature_names_path: Path = BASE_DIR / "models" / "feature_names.json"
    threshold: float = 0.5  # seuil utilise dans le notebook d'entrainement
    cors_origins: str = (
        "http://localhost:8081,http://localhost:19006,http://127.0.0.1:8081"
    )

    @property
    def cors_origins_list(self) -> list[str]:
        return [o.strip() for o in self.cors_origins.split(",") if o.strip()]


settings = Settings()