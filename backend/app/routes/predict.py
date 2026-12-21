import logging

from fastapi import APIRouter, HTTPException, Request

from app.schemas.prediction import PredictRequest, PredictResponse

logger = logging.getLogger("phishguard.routes")
router = APIRouter(prefix="/api", tags=["prediction"])


@router.post("/predict", response_model=PredictResponse)
def predict(payload: PredictRequest, request: Request) -> PredictResponse:
    predictor = request.app.state.predictor
    if not predictor.is_loaded:
        raise HTTPException(status_code=503, detail="The model is not available.")
    analyzed_url = payload.analyzed_url
    try:
        result = predictor.predict(analyzed_url)
    except Exception:
        logger.exception("Erreur pendant la prediction")
        raise HTTPException(status_code=500, detail="Internal error during the analysis.")
    result["url"] = payload.url
    result["analyzed_url"] = analyzed_url
    logger.info("Analyse -> %s (p=%.4f)", result["label"], result["probability"])
    return PredictResponse(**result)
