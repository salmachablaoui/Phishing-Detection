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
