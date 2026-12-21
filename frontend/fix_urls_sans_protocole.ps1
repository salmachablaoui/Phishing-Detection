# PhishGuard - Accepter les URLs sans protocole (ex. google.com).
# A lancer UNE fois, depuis la RACINE du projet (le dossier qui contient backend et frontend) :
#   powershell -ExecutionPolicy Bypass -File .\fix_urls_sans_protocole.ps1
$ErrorActionPreference = 'Stop'

if (-not ((Test-Path 'backend\app\main.py') -and (Test-Path 'frontend\app\scan.tsx'))) {
    Write-Host "ERREUR : lancez ce script depuis la racine du projet (PhishingProject), pas depuis backend ou frontend." -ForegroundColor Red
    exit 1
}

function Write-File($Path, $Content) {
    $full = Join-Path (Get-Location).Path $Path
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    # Sauvegarde de l'ancienne version (une seule fois) pour pouvoir revenir en arriere
    if ((Test-Path $full) -and -not (Test-Path ($full + '.bak'))) { Copy-Item $full ($full + '.bak') }
    [System.IO.File]::WriteAllText($full, $Content + "`n", (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "  ecrit : $Path"
}

Write-Host "Mise a jour des fichiers..."
Write-File 'backend\app\schemas\prediction.py' @'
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
'@

Write-File 'backend\app\routes\predict.py' @'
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
'@

Write-File 'frontend\services\validateUrl.ts' @'
export const MAX_URL_LENGTH = 2048;

// "http://", "https://", "ftp://"... (un protocole suivi de //)
const HAS_SCHEME = /^[a-z][a-z0-9+.-]*:\/\//i;
// "mailto:", "javascript:", "data:"... mais pas "example.com:8080"
const OTHER_SCHEME = /^[a-z][a-z0-9+.-]*:(?!\d+(?:[/?#]|$))/i;

/** Ajoute https:// si aucun protocole n'est saisi (comme le fait le backend). */
export function addDefaultScheme(value: string): string {
  return HAS_SCHEME.test(value) ? value : `https://${value}`;
}

/**
 * Validation cote client (memes regles que le backend, qui reste l'autorite).
 * Accepte "example.com" comme "https://example.com/page".
 * Retourne un message d'erreur, ou null si l'entree est acceptable.
 */
export function validateUrl(raw: string): string | null {
  const value = raw.trim();
  if (!value) return 'Please enter a URL or a domain name.';
  if (value.length > MAX_URL_LENGTH) return `The URL is too long (maximum ${MAX_URL_LENGTH} characters).`;
  if (/\s/.test(value)) return 'The URL must not contain spaces.';

  const hasScheme = HAS_SCHEME.test(value);
  if (!hasScheme && OTHER_SCHEME.test(value)) {
    return 'Unsupported link type. Enter a web address such as example.com or https://example.com.';
  }
  if (hasScheme && !/^https?:\/\//i.test(value)) return 'Only http:// and https:// links are supported.';

  const authority = addDefaultScheme(value).replace(/^https?:\/\//i, '').split(/[/?#]/)[0];
  const host = authority.replace(/^.*@/, '').replace(/:\d*$/, '');
  if (!host) return 'The URL must contain a domain name.';
  if (!hasScheme && !(host.includes('.') || host.toLowerCase() === 'localhost' || host.includes(':'))) {
    return 'Enter a valid domain name (for example example.com).';
  }
  return null;
}
'@

Write-File 'frontend\services\api.ts' @'
import { API_BASE_URL, REQUEST_TIMEOUT_MS } from '@/constants/config';

export type PredictionResult = {
  /** URL telle que saisie par l'utilisateur. */
  url: string;
  /** URL reellement analysee (https:// ajoute si aucun protocole n'a ete saisi). */
  analyzed_url: string;
  prediction: 0 | 1;
  label: 'Normal' | 'Malicious';
  /** Sortie du modele : probabilite que l'URL soit malveillante (0 a 1). */
  probability: number;
  features: Record<string, number>;
};

export type ApiErrorKind = 'network' | 'timeout' | 'validation' | 'server';

export class ApiError extends Error {
  kind: ApiErrorKind;
  constructor(kind: ApiErrorKind, message: string) {
    super(message);
    this.name = 'ApiError';
    this.kind = kind;
  }
}

/** Extrait un message lisible d'une reponse d'erreur FastAPI (422 : liste de {msg}). */
function extractDetail(body: unknown): string | null {
  const detail = (body as { detail?: unknown } | null)?.detail;
  if (typeof detail === 'string') return detail;
  if (Array.isArray(detail) && detail.length > 0) {
    const msg = (detail[0] as { msg?: unknown }).msg;
    if (typeof msg === 'string') return msg.replace(/^Value error, /, '');
  }
  return null;
}

export async function predictUrl(url: string, signal?: AbortSignal): Promise<PredictionResult> {
  const controller = new AbortController();
  let timedOut = false;
  const timer = setTimeout(() => {
    timedOut = true;
    controller.abort();
  }, REQUEST_TIMEOUT_MS);
  signal?.addEventListener('abort', () => controller.abort());

  try {
    const response = await fetch(`${API_BASE_URL}/api/predict`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ url }),
      signal: controller.signal,
    });

    let body: unknown = null;
    try {
      body = await response.json();
    } catch {
      body = null;
    }

    if (!response.ok) {
      const detail = extractDetail(body);
      if (response.status === 422) {
        throw new ApiError('validation', detail ?? 'The URL is not valid.');
      }
      throw new ApiError(
        'server',
        detail ?? `The server returned an error (${response.status}). Please try again.`,
      );
    }
    return body as PredictionResult;
  } catch (error) {
    if (error instanceof ApiError) throw error;
    if (timedOut) {
      throw new ApiError('timeout', 'The server took too long to answer. Please try again.');
    }
    if (controller.signal.aborted) throw error; // annulation volontaire
    throw new ApiError(
      'network',
      'Cannot reach the PhishGuard server. Make sure the backend is running and that your device is on the same network.',
    );
  } finally {
    clearTimeout(timer);
  }
}
'@

Write-File 'frontend\components\ResultCard.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import { useState } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import Animated, { FadeInDown } from 'react-native-reanimated';

import { colors, radii } from '@/constants/theme';
import type { PredictionResult } from '@/services/api';

const BORDERLINE_MARGIN = 0.15; // zone d'incertitude autour du seuil de 0.5

export function ResultCard({ result }: { result: PredictionResult }) {
  const [showFeatures, setShowFeatures] = useState(false);

  const malicious = result.prediction === 1;
  const accent = malicious ? colors.danger : colors.safe;
  const accentText = malicious ? '#FF7B7B' : '#4ADE80';
  const percent = Math.round(result.probability * 1000) / 10;
  const borderline = Math.abs(result.probability - 0.5) < BORDERLINE_MARGIN;

  const title = malicious ? 'MALICIOUS' : 'NORMAL';
  const summary = malicious
    ? 'The model considers this URL likely to be malicious.'
    : 'The model found no strong phishing pattern in this URL.';
  const explanation = malicious
    ? 'Its structure resembles patterns often seen in phishing or malicious links. Avoid opening it and never enter personal information or passwords on it.'
    : 'This is only an estimate based on the text of the URL. It does not guarantee that the website is safe.';

  return (
    <Animated.View
      entering={FadeInDown.duration(450)}
      style={[
        styles.card,
        { borderColor: accent, backgroundColor: malicious ? colors.dangerBg : colors.safeBg },
      ]}
      accessibilityLiveRegion="polite"
      accessibilityLabel={`Result: ${title}. Malicious probability ${percent} percent.`}>
      <View style={styles.header}>
        <View style={[styles.iconWrap, { backgroundColor: accent }]}>
          <Ionicons name={malicious ? 'warning' : 'shield-checkmark'} size={28} color={colors.white} />
        </View>
        <View style={styles.headerText}>
          <Text style={[styles.label, { color: accentText }]}>{title}</Text>
          <Text style={styles.summary}>{summary}</Text>
        </View>
      </View>

      <View style={styles.block}>
        <Text style={styles.blockLabel}>Submitted URL</Text>
        <Text style={styles.url} selectable>
          {result.url}
        </Text>
        {result.analyzed_url !== result.url ? (
          <View style={styles.borderline}>
            <Ionicons name="alert-circle-outline" size={18} color={colors.warning} />
            <Text style={styles.borderlineText}>
              No protocol was given, so it was analyzed as{' '}
              <Text style={styles.analyzedUrl}>{result.analyzed_url}</Text>. The model was trained on
              complete URLs, so results for bare domains are less reliable.
            </Text>
          </View>
        ) : null}
      </View>

      <View style={styles.block}>
        <View style={styles.rowBetween}>
          <Text style={styles.blockLabel}>Model probability (malicious)</Text>
          <Text style={[styles.percent, { color: accentText }]}>{percent.toFixed(1)}%</Text>
        </View>
        <View style={styles.barTrack}>
          <View style={[styles.barFill, { width: `${Math.max(percent, 1)}%`, backgroundColor: accent }]} />
          <View style={styles.threshold} />
        </View>
        <View style={styles.rowBetween}>
          <Text style={styles.barHint}>0%</Text>
          <Text style={styles.barHint}>Decision threshold: 50%</Text>
          <Text style={styles.barHint}>100%</Text>
        </View>
      </View>

      <Text style={styles.explanation}>{explanation}</Text>

      {borderline ? (
        <View style={styles.borderline}>
          <Ionicons name="alert-circle-outline" size={18} color={colors.warning} />
          <Text style={styles.borderlineText}>
            The score is close to the decision threshold, so treat this result with extra caution.
          </Text>
        </View>
      ) : null}

      <View style={styles.disclaimer}>
        <Ionicons name="information-circle-outline" size={18} color={colors.textFaint} />
        <Text style={styles.disclaimerText}>
          Model-based prediction only. PhishGuard never opens the link and cannot guarantee that a URL is
          safe or malicious.
        </Text>
      </View>

      <Pressable
        onPress={() => setShowFeatures((v) => !v)}
        accessibilityRole="button"
        accessibilityState={{ expanded: showFeatures }}
        style={styles.toggle}>
        <Text style={styles.toggleText}>{showFeatures ? 'Hide' : 'Show'} extracted features</Text>
        <Ionicons name={showFeatures ? 'chevron-up' : 'chevron-down'} size={18} color={colors.primaryLight} />
      </Pressable>

      {showFeatures ? (
        <View style={styles.features}>
          {Object.entries(result.features).map(([name, value]) => (
            <View key={name} style={styles.featureRow}>
              <Text style={styles.featureName}>{name}</Text>
              <Text style={styles.featureValue}>{value}</Text>
            </View>
          ))}
        </View>
      ) : null}
    </Animated.View>
  );
}

const styles = StyleSheet.create({
  card: { padding: 20, gap: 16, borderRadius: radii.lg, borderWidth: 1.5 },
  header: { flexDirection: 'row', alignItems: 'center', gap: 14 },
  iconWrap: { width: 52, height: 52, borderRadius: radii.md, alignItems: 'center', justifyContent: 'center' },
  headerText: { flex: 1, gap: 2 },
  label: { fontSize: 28, fontWeight: '900', letterSpacing: 1 },
  summary: { color: colors.text, fontSize: 15, lineHeight: 21 },
  block: { gap: 6 },
  blockLabel: { color: colors.textMuted, fontSize: 13, fontWeight: '700' },
  url: {
    color: colors.text,
    fontSize: 14,
    lineHeight: 20,
    padding: 12,
    borderRadius: radii.sm,
    backgroundColor: 'rgba(6, 14, 31, 0.6)',
    wordBreak: 'break-all',
  } as object,
  rowBetween: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
  percent: { fontSize: 22, fontWeight: '800' },
  barTrack: { height: 10, borderRadius: 5, backgroundColor: 'rgba(6, 14, 31, 0.7)', overflow: 'visible' },
  barFill: { height: 10, borderRadius: 5 },
  threshold: {
    position: 'absolute',
    left: '50%',
    top: -3,
    width: 2,
    height: 16,
    backgroundColor: colors.textMuted,
  },
  barHint: { color: colors.textFaint, fontSize: 12 },
  explanation: { color: colors.textMuted, fontSize: 15, lineHeight: 22 },
  borderline: {
    flexDirection: 'row',
    gap: 8,
    alignItems: 'flex-start',
    padding: 12,
    borderRadius: radii.sm,
    backgroundColor: 'rgba(245, 158, 11, 0.1)',
  },
  borderlineText: { flex: 1, color: colors.textMuted, fontSize: 13, lineHeight: 19 },
  analyzedUrl: { color: colors.text, fontWeight: '700' },
  disclaimer: { flexDirection: 'row', gap: 8, alignItems: 'flex-start' },
  disclaimerText: { flex: 1, color: colors.textFaint, fontSize: 13, lineHeight: 19 },
  toggle: { flexDirection: 'row', alignItems: 'center', gap: 6, minHeight: 44 },
  toggleText: { color: colors.primaryLight, fontSize: 14, fontWeight: '700' },
  features: { gap: 6, padding: 12, borderRadius: radii.sm, backgroundColor: 'rgba(6, 14, 31, 0.6)' },
  featureRow: { flexDirection: 'row', justifyContent: 'space-between' },
  featureName: { color: colors.textMuted, fontSize: 13 },
  featureValue: { color: colors.text, fontSize: 13, fontWeight: '700' },
});
'@

Write-File 'frontend\components\UrlInput.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import * as Clipboard from 'expo-clipboard';
import { useRef, type ComponentRef } from 'react';
import { Pressable, StyleSheet, Text, TextInput, View } from 'react-native';

import { colors, layout, radii } from '@/constants/theme';

type Props = {
  value: string;
  onChangeText: (text: string) => void;
  onSubmit: () => void;
  error?: string | null;
  editable?: boolean;
};

export function UrlInput({ value, onChangeText, onSubmit, error, editable = true }: Props) {
  const inputRef = useRef<ComponentRef<typeof TextInput>>(null);

  const paste = async () => {
    try {
      const text = await Clipboard.getStringAsync();
      if (text) onChangeText(text.trim());
    } catch {
      // Le presse-papiers peut etre indisponible ou refuse (navigateur) : on ignore.
    }
    inputRef.current?.focus();
  };

  return (
    <View style={styles.wrap}>
      <Text style={styles.label} nativeID="url-label">
        URL to analyze
      </Text>
      <View style={[styles.field, !!error && styles.fieldError]}>
        <Ionicons name="link-outline" size={20} color={colors.textFaint} />
        <TextInput
          ref={inputRef}
          value={value}
          onChangeText={onChangeText}
          onSubmitEditing={onSubmit}
          editable={editable}
          placeholder="example.com or https://example.com/login"
          placeholderTextColor={colors.textFaint}
          autoCapitalize="none"
          autoCorrect={false}
          spellCheck={false}
          keyboardType="url"
          returnKeyType="go"
          accessibilityLabel="URL to analyze"
          accessibilityLabelledBy="url-label"
          style={styles.input}
        />
        {value.length > 0 && editable ? (
          <Pressable
            onPress={() => onChangeText('')}
            accessibilityRole="button"
            accessibilityLabel="Clear the URL"
            hitSlop={10}>
            <Ionicons name="close-circle" size={20} color={colors.textFaint} />
          </Pressable>
        ) : null}
        <Pressable
          onPress={paste}
          disabled={!editable}
          accessibilityRole="button"
          accessibilityLabel="Paste from clipboard"
          style={styles.pasteButton}>
          <Ionicons name="clipboard-outline" size={18} color={colors.primaryLight} />
          <Text style={styles.pasteText}>Paste</Text>
        </Pressable>
      </View>
      {error ? (
        <View style={styles.errorRow} accessibilityLiveRegion="polite">
          <Ionicons name="alert-circle" size={16} color={colors.danger} />
          <Text style={styles.errorText}>{error}</Text>
        </View>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  wrap: { gap: 8 },
  label: { color: colors.text, fontSize: 15, fontWeight: '700' },
  field: {
    minHeight: layout.minTouch + 4,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
    paddingLeft: 14,
    paddingRight: 8,
    borderRadius: radii.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.bg,
  },
  fieldError: { borderColor: colors.danger },
  input: {
    flex: 1,
    minHeight: layout.minTouch,
    color: colors.text,
    fontSize: 16,
    outlineStyle: 'none',
  } as object,
  pasteButton: {
    minHeight: 36,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    paddingHorizontal: 12,
    borderRadius: radii.sm,
    backgroundColor: colors.surfaceAlt,
  },
  pasteText: { color: colors.primaryLight, fontSize: 14, fontWeight: '700' },
  errorRow: { flexDirection: 'row', alignItems: 'center', gap: 6 },
  errorText: { flex: 1, color: '#FF8A8A', fontSize: 14 },
});
'@

Write-Host ""
Write-Host "Termine. Le backend (uvicorn --reload) se recharge tout seul ; rechargez la page web ou secouez Expo Go." -ForegroundColor Green