import AsyncStorage from '@react-native-async-storage/async-storage';

import type { PredictionResult } from '@/services/api';

const STORAGE_KEY = 'phishguard.history.v1';
const MAX_ENTRIES = 100;

export type HistoryEntry = {
  id: string;
  url: string;
  label: 'Normal' | 'Malicious';
  prediction: 0 | 1;
  /** Probabilite (0 a 1) que l'URL soit malveillante, telle que renvoyee par le modele. */
  probability: number;
  /** Date et heure de l'analyse (ISO 8601). */
  scannedAt: string;
};

type Listener = (entries: HistoryEntry[]) => void;

const listeners = new Set<Listener>();
let cache: HistoryEntry[] | null = null;

function isEntry(value: unknown): value is HistoryEntry {
  if (typeof value !== 'object' || value === null) return false;
  const v = value as Record<string, unknown>;
  return (
    typeof v.id === 'string' &&
    typeof v.url === 'string' &&
    (v.label === 'Normal' || v.label === 'Malicious') &&
    (v.prediction === 0 || v.prediction === 1) &&
    typeof v.probability === 'number' &&
    typeof v.scannedAt === 'string'
  );
}

async function persist(entries: HistoryEntry[]): Promise<void> {
  cache = entries;
  listeners.forEach((listener) => listener(entries));
  try {
    await AsyncStorage.setItem(STORAGE_KEY, JSON.stringify(entries));
  } catch {
    // Stockage indisponible : l'historique reste valable pour la session en cours.
  }
}

export async function loadHistory(): Promise<HistoryEntry[]> {
  if (cache) return cache;
  try {
    const raw = await AsyncStorage.getItem(STORAGE_KEY);
    const parsed: unknown = raw ? JSON.parse(raw) : [];
    cache = Array.isArray(parsed) ? parsed.filter(isEntry) : [];
  } catch {
    cache = [];
  }
  return cache;
}

export async function addHistoryEntry(result: PredictionResult): Promise<void> {
  const entries = await loadHistory();
  const entry: HistoryEntry = {
    id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
    url: result.url,
    label: result.label,
    prediction: result.prediction,
    probability: result.probability,
    scannedAt: new Date().toISOString(),
  };
  await persist([entry, ...entries].slice(0, MAX_ENTRIES));
}

export async function removeHistoryEntry(id: string): Promise<void> {
  const entries = await loadHistory();
  await persist(entries.filter((e) => e.id !== id));
}

export async function clearHistory(): Promise<void> {
  await persist([]);
}

export function subscribeHistory(listener: Listener): () => void {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}
