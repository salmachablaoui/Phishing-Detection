"""Schemas Pydantic : validation des entrees et structure des reponses."""
import re
from urllib.parse import urlparse

from pydantic import BaseModel, Field, field_validator

MAX_URL_LENGTH = 2048
DEFAULT_SCHEME = "https://"

# "http://", "https://", "ftp://"... (un schema suivi de //)
_HAS_SCHEME = re.compile(r"^[a-zA-Z][a-zA-Z0-9+.-]*://")
# "mailto:", "javascript:", "data:"... (schema sans //), mais pas "example.com:8080"
_OTHER_SCHEME = re.compile(r"^[a-zA-Z][a-zA-Z0-9+.-]*:(?!\d+(?:[/?#]|$))")


def add_default_scheme(value: str) -> str:
    """Ajoute https:// si aucun protocole n'est donne, comme le fait un navigateur."""
    return value if _HAS_SCHEME.match(value) else DEFAULT_SCHEME + value


class PredictRequest(BaseModel):
    url: str = Field(..., examples=["https://example.com", "example.com/login"])

    @field_validator("url")
    @classmethod
    def validate_url(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("The URL cannot be empty.")
        if len(value) > MAX_URL_LENGTH:
            raise ValueError(f"The URL is too long (maximum {MAX_URL_LENGTH} characters).")
        if any(c.isspace() or ord(c) < 32 for c in value):
            raise ValueError("The URL must not contain spaces or control characters.")

        had_scheme = bool(_HAS_SCHEME.match(value))
        if not had_scheme and _OTHER_SCHEME.match(value):
            raise ValueError(
                "Unsupported link type. Enter a web address such as example.com or https://example.com."
            )
        try:
            parsed = urlparse(add_default_scheme(value))
            host = parsed.hostname
        except ValueError:
            raise ValueError("Malformed URL.")
        if parsed.scheme not in ("http", "https"):
            raise ValueError("Only http:// and https:// links are supported.")
        if not parsed.netloc or not host:
            raise ValueError("The URL does not contain a domain name.")
        # Sans protocole, on exige quelque chose qui ressemble a un domaine ou a une adresse IP
        if not had_scheme and not ("." in host or host.lower() == "localhost" or ":" in host):
            raise ValueError("Enter a valid domain name (for example example.com).")
        return value

    @property
    def analyzed_url(self) -> str:
        """URL reellement analysee (avec https:// ajoute si aucun protocole n'a ete saisi)."""
        return add_default_scheme(self.url)


class PredictResponse(BaseModel):
    url: str = Field(..., description="URL telle que saisie")
    analyzed_url: str = Field(..., description="URL analysee par le modele (protocole ajoute si absent)")
    prediction: int = Field(..., description="0 = Normal, 1 = Malicious")
    label: str
    probability: float = Field(..., description="Probabilite (sortie du modele) que l'URL soit malveillante")
    features: dict[str, int]
