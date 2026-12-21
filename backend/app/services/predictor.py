"""Chargement du modele Keras et inference."""
import json
import logging
from pathlib import Path

import numpy as np

from app.services.feature_extractor import FEATURE_NAMES, extract_features

logger = logging.getLogger("phishguard.predictor")


class Predictor:
    def __init__(self, model_path: Path, feature_names_path: Path, threshold: float):
        self.model_path = model_path
        self.feature_names_path = feature_names_path
        self.threshold = threshold
        self.model = None

    def load(self) -> None:
        # Import tardif : TensorFlow est lourd, on ne le charge qu'au demarrage de l'API
        from keras.models import load_model

        names = json.loads(self.feature_names_path.read_text(encoding="utf-8"))
        if names != FEATURE_NAMES:
            raise RuntimeError(
                "feature_names.json ne correspond pas a l'ordre des features du code."
            )
        # compile=False : inutile pour l'inference (supprime l'avertissement sur l'optimiseur)
        model = load_model(self.model_path, compile=False)
        if tuple(model.input_shape) != (None, len(FEATURE_NAMES)):
            raise RuntimeError(
                f"Forme d'entree inattendue : {model.input_shape}, "
                f"attendu (None, {len(FEATURE_NAMES)})."
            )
        self.model = model
        logger.info("Modele charge : %s (entree %s)", self.model_path.name, model.input_shape)

    @property
    def is_loaded(self) -> bool:
        return self.model is not None

    def predict(self, url: str) -> dict:
        if self.model is None:
            raise RuntimeError("Modele non charge.")
        features = extract_features(url)
        x = np.array([[features[n] for n in FEATURE_NAMES]], dtype="float32")
        if x.shape != (1, len(FEATURE_NAMES)):
            raise RuntimeError(f"Dimension d'entree invalide : {x.shape}")
        probability = float(self.model(x, training=False).numpy()[0][0])
        prediction = 1 if probability >= self.threshold else 0
        return {
            "url": url,
            "prediction": prediction,
            "label": "Malicious" if prediction == 1 else "Normal",
            "probability": probability,  # sortie sigmoide = probabilite de la classe 1 (Malicious)
            "features": features,
        }