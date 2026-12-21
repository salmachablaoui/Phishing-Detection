"""Verifie que le backend reproduit les resultats du notebook sur 8 URLs de reference.

Pour chaque URL : (1) les 16 features doivent etre identiques a celles de Url_Processed.csv,
(2) la probabilite doit correspondre a celle calculee dans Colab (tolerance 1e-4).

Lancer depuis le dossier backend :  python tests/check_reference.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from app.config import settings
from app.services.feature_extractor import FEATURE_NAMES, extract_features
from app.services.predictor import Predictor

# (url, [16 features dans l'ordre de FEATURE_NAMES], probabilite Colab)
REFERENCE = [
    ("http://centralassociatesltd.com/richieeee/index.php",
     [24, 20, 9, 0, 0, 0, 0, 2, 0, 1, 0, 0, 0, 44, 2, 1], 0.997929),
    ("https://www.sbsmnlaw.com/attorney-profiles/",
     [16, 19, 17, 1, 0, 0, 0, 2, 0, 1, 1, 1, 0, 35, 2, 1], 0.031509),
    ("https://www.encyclopedia.com/video/dr_g23qi9hg-che-guevara-song-hasta-siempre.aspx",
     [20, 54, 5, 5, 0, 0, 0, 3, 0, 1, 1, 1, 3, 65, 2, 1], 0.004768),
    ("https://www.californiabeat.org/2010/08/02/the-end-of-an-era-farewell-to-the-transbay-terminal",
     [22, 63, 4, 9, 0, 0, 0, 2, 0, 1, 1, 1, 8, 67, 4, 1], 0.010890),
    ("https://www.ccdr.org/joan_p_kealiinohomoku.html",
     [12, 27, 26, 0, 0, 0, 0, 3, 0, 1, 1, 1, 0, 38, 1, 1], 0.022441),
    ("https://www.myspace.com/vylan",
     [15, 6, 5, 0, 0, 0, 0, 2, 0, 1, 1, 1, 0, 23, 1, 1], 0.024034),
    ("http://xjbctcky.com/images/?app=com-d3&amp;us.battle.net/login/enhttp=",
     [12, 8, 6, 1, 0, 1, 0, 3, 2, 2, 0, 0, 1, 53, 2, 1], 0.999041),
    ("https://www.en.wikipedia.org/wiki/Place_du_Portage",
     [20, 22, 4, 0, 0, 0, 0, 3, 0, 1, 1, 1, 0, 40, 2, 1], 0.023200),
]


def main() -> int:
    predictor = Predictor(settings.model_path, settings.feature_names_path, settings.threshold)
    predictor.load()
    failures = 0
    for url, expected_features, expected_proba in REFERENCE:
        got = extract_features(url)
        got_list = [got[n] for n in FEATURE_NAMES]
        result = predictor.predict(url)
        features_ok = got_list == expected_features
        proba_ok = abs(result["probability"] - expected_proba) < 1e-4
        status = "OK  " if features_ok and proba_ok else "FAIL"
        print(f"{status} p={result['probability']:.6f} (attendu {expected_proba:.6f}) {result['label']:<9} {url[:60]}")
        if not features_ok:
            diffs = [(n, e, g) for n, e, g in zip(FEATURE_NAMES, expected_features, got_list) if e != g]
            print("     features differentes (nom, attendu, obtenu) :", diffs)
        failures += not (features_ok and proba_ok)
    print("\nTOUS LES TESTS PASSENT" if failures == 0 else f"\n{failures} echec(s)")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())