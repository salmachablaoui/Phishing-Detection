import { useCallback, useRef, useState } from 'react';

import { ApiError, predictUrl, type PredictionResult } from '@/services/api';

type ScanState =
  | { status: 'idle' }
  | { status: 'loading' }
  | { status: 'success'; result: PredictionResult }
  | { status: 'error'; message: string; kind: ApiError['kind'] | 'unknown' };

/** Gere l'analyse d'une URL : etat (inactif, chargement, succes, erreur) et annulation. */
export function useScan() {
  const [state, setState] = useState<ScanState>({ status: 'idle' });
  const controllerRef = useRef<AbortController | null>(null);

  const scan = useCallback(async (url: string) => {
    controllerRef.current?.abort(); // annule une analyse precedente encore en cours
    const controller = new AbortController();
    controllerRef.current = controller;
    setState({ status: 'loading' });
    try {
      const result = await predictUrl(url, controller.signal);
      if (controllerRef.current === controller) setState({ status: 'success', result });
    } catch (error) {
      if (controllerRef.current !== controller || controller.signal.aborted) return;
      if (error instanceof ApiError) {
        setState({ status: 'error', message: error.message, kind: error.kind });
      } else {
        setState({ status: 'error', message: 'Something went wrong. Please try again.', kind: 'unknown' });
      }
    }
  }, []);

  const reset = useCallback(() => {
    controllerRef.current?.abort();
    controllerRef.current = null;
    setState({ status: 'idle' });
  }, []);

  return { state, scan, reset };
}
