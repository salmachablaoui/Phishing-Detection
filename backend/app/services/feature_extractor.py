"""Extraction des 16 features d'une URL.

Ce module reproduit A L'IDENTIQUE la logique de CleaningData.ipynb
(cellules 15, 16, 19, 20, 21, 22, 26) : memes formules, meme ordre, memes
valeurs (use_of_ip vaut -1 si IP detectee, 1 sinon).
Aucune requete reseau : seule la chaine de caracteres est analysee.
"""
import re
from urllib.parse import ParseResult, urlparse

# Ordre exact des colonnes utilisees a l'entrainement (Training_Phishing.ipynb, cellule 13)
FEATURE_NAMES: list[str] = [
    "hostname_length",
    "path_length",
    "fd_length",
    "count-",
    "count@",
    "count?",
    "count%",
    "count.",
    "count=",
    "count-http",
    "count-https",
    "count-www",
    "count-digits",
    "count-letters",
    "count_dir",
    "use_of_ip",
]

# Expression reguliere copiee telle quelle du notebook (y compris ses particularites :
# le "/" final obligatoire apres l'IPv4 et l'absence de "|" avant le bloc IPv6).
_IP_REGEX = re.compile(
    r"(([01]?\d\d?|2[0-4]\d|25[0-5])\.([01]?\d\d?|2[0-4]\d|25[0-5])\."
    r"([01]?\d\d?|2[0-4]\d|25[0-5])\.([01]?\d\d?|2[0-4]\d|25[0-5])\/)|"
    r"((0x[0-9a-fA-F]{1,2})\.(0x[0-9a-fA-F]{1,2})\.(0x[0-9a-fA-F]{1,2})\.(0x[0-9a-fA-F]{1,2})\/)"
    r"(?:[a-fA-F0-9]{1,4}:){7}[a-fA-F0-9]{1,4}"
)


def _safe_urlparse(url: str) -> ParseResult:
    try:
        return urlparse(str(url))
    except ValueError:
        return urlparse("")


def _having_ip_address(url: str) -> int:
    return -1 if _IP_REGEX.search(url) else 1


def extract_features(url: str) -> dict[str, int]:
    """Retourne les 16 features dans l'ordre de FEATURE_NAMES."""
    url = str(url)
    parsed = _safe_urlparse(url)
    hostname, path = parsed.netloc, parsed.path

    try:
        fd_length = len(path.split("/")[1])
    except IndexError:
        fd_length = 0

    features = {
        "hostname_length": len(hostname),
        "path_length": len(path),
        "fd_length": fd_length,
        "count-": url.count("-"),
        "count@": url.count("@"),
        "count?": url.count("?"),
        "count%": url.count("%"),
        "count.": url.count("."),
        "count=": url.count("="),
        "count-http": url.count("http"),
        "count-https": url.count("https"),
        "count-www": url.count("www"),
        "count-digits": sum(1 for c in url if c.isnumeric()),
        "count-letters": sum(1 for c in url if c.isalpha()),
        "count_dir": path.count("/"),
        "use_of_ip": _having_ip_address(url),
    }
    # Garde-fou : l'ordre et les noms doivent rester ceux de l'entrainement
    assert list(features) == FEATURE_NAMES
    return features