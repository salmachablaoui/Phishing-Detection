# PhishGuard - Phase 3 / etape 3 : historique local + page About (fin de la Phase 3).
# A lancer UNE fois, depuis le dossier frontend :
#   powershell -ExecutionPolicy Bypass -File .\setup_history_about.ps1
$ErrorActionPreference = 'Stop'

if (-not ((Test-Path 'package.json') -and (Test-Path 'services\api.ts'))) {
    Write-Host "ERREUR : lancez ce script depuis le dossier 'frontend' (etape scanner deja appliquee)." -ForegroundColor Red
    exit 1
}

function Write-File($Path, $Content) {
    $full = Join-Path (Get-Location).Path $Path
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    [System.IO.File]::WriteAllText($full, $Content + "`n", (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "  ecrit : $Path"
}

Write-Host "Creation des fichiers..."
Write-File 'services\historyStorage.ts' @'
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
'@

Write-File 'hooks\useHistory.ts' @'
import { useEffect, useState } from 'react';

import {
  clearHistory,
  loadHistory,
  removeHistoryEntry,
  subscribeHistory,
  type HistoryEntry,
} from '@/services/historyStorage';

/** Historique local des analyses, synchronise entre les ecrans. */
export function useHistory() {
  const [entries, setEntries] = useState<HistoryEntry[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let active = true;
    loadHistory().then((loaded) => {
      if (!active) return;
      setEntries(loaded);
      setLoading(false);
    });
    const unsubscribe = subscribeHistory((updated) => {
      if (active) setEntries(updated);
    });
    return () => {
      active = false;
      unsubscribe();
    };
  }, []);

  return { entries, loading, remove: removeHistoryEntry, clear: clearHistory };
}
'@

Write-File 'components\HistoryItem.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import { Pressable, StyleSheet, Text, View } from 'react-native';

import { colors, layout, radii } from '@/constants/theme';
import type { HistoryEntry } from '@/services/historyStorage';

type Props = {
  entry: HistoryEntry;
  onRescan: () => void;
  onRemove: () => void;
};

function formatDate(iso: string): string {
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return '';
  return date.toLocaleString([], {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

export function HistoryItem({ entry, onRescan, onRemove }: Props) {
  const malicious = entry.prediction === 1;
  const accent = malicious ? colors.danger : colors.safe;
  const accentText = malicious ? '#FF7B7B' : '#4ADE80';
  const percent = Math.round(entry.probability * 1000) / 10;

  return (
    <View
      style={[styles.item, { borderLeftColor: accent }]}
      accessibilityLabel={`${malicious ? 'Malicious' : 'Normal'}, ${percent} percent, ${entry.url}`}>
      <View style={[styles.icon, { backgroundColor: malicious ? colors.dangerBg : colors.safeBg }]}>
        <Ionicons name={malicious ? 'warning' : 'shield-checkmark'} size={22} color={accent} />
      </View>

      <View style={styles.body}>
        <View style={styles.topRow}>
          <Text style={[styles.label, { color: accentText }]}>{malicious ? 'MALICIOUS' : 'NORMAL'}</Text>
          <Text style={styles.percent}>{percent.toFixed(1)}% malicious</Text>
        </View>
        <Text style={styles.url} numberOfLines={2} selectable>
          {entry.url}
        </Text>
        <Text style={styles.date}>{formatDate(entry.scannedAt)}</Text>
      </View>

      <View style={styles.actions}>
        <Pressable
          onPress={onRescan}
          accessibilityRole="button"
          accessibilityLabel="Scan this URL again"
          style={styles.iconButton}>
          <Ionicons name="refresh" size={20} color={colors.primaryLight} />
        </Pressable>
        <Pressable
          onPress={onRemove}
          accessibilityRole="button"
          accessibilityLabel="Delete this entry"
          style={styles.iconButton}>
          <Ionicons name="trash-outline" size={20} color={colors.textMuted} />
        </Pressable>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  item: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    padding: 14,
    borderRadius: radii.md,
    borderWidth: 1,
    borderLeftWidth: 4,
    borderColor: colors.border,
    backgroundColor: colors.surface,
  },
  icon: { width: 40, height: 40, borderRadius: radii.sm, alignItems: 'center', justifyContent: 'center' },
  body: { flex: 1, gap: 3 },
  topRow: { flexDirection: 'row', alignItems: 'center', gap: 10, flexWrap: 'wrap' },
  label: { fontSize: 14, fontWeight: '900', letterSpacing: 0.8 },
  percent: { color: colors.textMuted, fontSize: 13 },
  url: { color: colors.text, fontSize: 14, lineHeight: 20, wordBreak: 'break-all' } as object,
  date: { color: colors.textFaint, fontSize: 12 },
  actions: { flexDirection: 'row', gap: 2 },
  iconButton: {
    width: layout.minTouch - 6,
    height: layout.minTouch - 6,
    borderRadius: radii.sm,
    alignItems: 'center',
    justifyContent: 'center',
  },
});
'@

Write-File 'app\history.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import { useRouter } from 'expo-router';
import { useState } from 'react';
import { ActivityIndicator, StyleSheet, Text, View } from 'react-native';

import { Button } from '@/components/Button';
import { HistoryItem } from '@/components/HistoryItem';
import { Screen } from '@/components/Screen';
import { colors, radii } from '@/constants/theme';
import { useHistory } from '@/hooks/useHistory';

export default function HistoryScreen() {
  const router = useRouter();
  const { entries, loading, remove, clear } = useHistory();
  const [confirming, setConfirming] = useState(false);

  return (
    <Screen>
      <View style={styles.container}>
        <View style={styles.header}>
          <View style={styles.headerText}>
            <Text accessibilityRole="header" style={styles.title}>
              Scan History
            </Text>
            <Text style={styles.subtitle}>
              Your latest analyses, stored only on this device ({entries.length}/100).
            </Text>
          </View>
          {entries.length > 0 && !confirming ? (
            <Button label="Clear all" variant="secondary" icon="trash-outline" onPress={() => setConfirming(true)} />
          ) : null}
        </View>

        {confirming ? (
          <View style={styles.confirm} accessibilityLiveRegion="polite">
            <Text style={styles.confirmText}>Delete the whole history? This cannot be undone.</Text>
            <View style={styles.confirmActions}>
              <Button label="Cancel" variant="secondary" onPress={() => setConfirming(false)} />
              <Button
                label="Delete"
                onPress={() => {
                  clear();
                  setConfirming(false);
                }}
              />
            </View>
          </View>
        ) : null}

        {loading ? (
          <ActivityIndicator color={colors.accent} style={styles.loader} />
        ) : entries.length === 0 ? (
          <View style={styles.empty}>
            <Ionicons name="time-outline" size={44} color={colors.textFaint} />
            <Text style={styles.emptyTitle}>No scans yet</Text>
            <Text style={styles.emptyText}>The URLs you analyze will appear here.</Text>
            <Button label="Scan a URL" icon="scan" onPress={() => router.push('/scan')} />
          </View>
        ) : (
          <View style={styles.list}>
            {entries.map((entry) => (
              <HistoryItem
                key={entry.id}
                entry={entry}
                onRescan={() => router.push({ pathname: '/scan', params: { url: entry.url } })}
                onRemove={() => remove(entry.id)}
              />
            ))}
          </View>
        )}
      </View>
    </Screen>
  );
}

const styles = StyleSheet.create({
  container: { width: '100%', maxWidth: 760, alignSelf: 'center', gap: 20 },
  header: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 16, flexWrap: 'wrap' },
  headerText: { flex: 1, minWidth: 220, gap: 6 },
  title: { color: colors.text, fontSize: 32, fontWeight: '900' },
  subtitle: { color: colors.textMuted, fontSize: 15, lineHeight: 22 },
  confirm: {
    gap: 12,
    padding: 16,
    borderRadius: radii.md,
    borderWidth: 1,
    borderColor: 'rgba(239, 68, 68, 0.5)',
    backgroundColor: colors.dangerBg,
  },
  confirmText: { color: colors.text, fontSize: 15 },
  confirmActions: { flexDirection: 'row', gap: 12, flexWrap: 'wrap' },
  loader: { marginVertical: 40 },
  list: { gap: 10 },
  empty: {
    alignItems: 'center',
    gap: 10,
    padding: 32,
    borderRadius: radii.lg,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
  },
  emptyTitle: { color: colors.text, fontSize: 20, fontWeight: '800' },
  emptyText: { color: colors.textMuted, fontSize: 15, marginBottom: 8, textAlign: 'center' },
});
'@

Write-File 'constants\project.ts' @'
/**
 * Informations affichees dans la page About.
 * Renseignez les champs ci-dessous : un champ vide n'est pas affiche.
 */
export const PROJECT_INFO = {
  authors: '', // ex. 'Salma ...'
  institution: '', // ex. 'ENSIASD, Taroudant'
  supervisor: '', // ex. 'Pr. ...'
  academicYear: '', // ex. '2026/2027'
};
'@

Write-File 'app\about.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import type { ComponentProps, ReactNode } from 'react';
import { StyleSheet, Text, View } from 'react-native';

import { Screen } from '@/components/Screen';
import { PROJECT_INFO } from '@/constants/project';
import { colors, radii } from '@/constants/theme';
import { useBreakpoint } from '@/hooks/useBreakpoint';

type IconName = ComponentProps<typeof Ionicons>['name'];

const FEATURES = [
  'hostname_length',
  'path_length',
  'fd_length',
  'count-',
  'count@',
  'count?',
  'count%',
  'count.',
  'count=',
  'count-http',
  'count-https',
  'count-www',
  'count-digits',
  'count-letters',
  'count_dir',
  'use_of_ip',
];

const MODEL_FACTS: [string, string][] = [
  ['Type', 'Multi-Layer Perceptron (MLP), TensorFlow / Keras'],
  ['Task', 'Binary classification: 0 = Normal, 1 = Malicious'],
  ['Input', '16 numerical features extracted from the URL text'],
  ['Layers', 'Dense 32 (ReLU), Dense 16 (ReLU), Dense 8 (ReLU), Dense 1 (sigmoid)'],
  ['Parameters', '1,217'],
  ['Output', 'Probability that the URL is malicious (decision threshold: 0.5)'],
];

const TECHNOLOGIES: { icon: IconName; title: string; items: string }[] = [
  { icon: 'phone-portrait-outline', title: 'Frontend', items: 'React Native, Expo, Expo Router, TypeScript, React Native Web' },
  { icon: 'server-outline', title: 'Backend', items: 'Python, FastAPI, Uvicorn, Pydantic' },
  { icon: 'hardware-chip-outline', title: 'Machine Learning', items: 'TensorFlow, Keras, NumPy' },
];

const PIPELINE = [
  'You submit a URL in the app',
  'The FastAPI backend validates it',
  'The 16 features are extracted from the text',
  'The trained MLP computes a probability',
  'The app displays the prediction',
];

function Card({ icon, title, children }: { icon: IconName; title: string; children: ReactNode }) {
  return (
    <View style={styles.card}>
      <View style={styles.cardHeader}>
        <View style={styles.cardIcon}>
          <Ionicons name={icon} size={20} color={colors.accent} />
        </View>
        <Text accessibilityRole="header" style={styles.cardTitle}>
          {title}
        </Text>
      </View>
      {children}
    </View>
  );
}

export default function AboutScreen() {
  const { isMobile } = useBreakpoint();
  const academic = [
    ['Authors', PROJECT_INFO.authors],
    ['Institution', PROJECT_INFO.institution],
    ['Supervisor', PROJECT_INFO.supervisor],
    ['Academic year', PROJECT_INFO.academicYear],
  ].filter(([, value]) => value);

  return (
    <Screen>
      <View style={styles.container}>
        <View style={styles.header}>
          <Text accessibilityRole="header" style={styles.title}>
            About PhishGuard
          </Text>
          <Text style={styles.lead}>
            PhishGuard is an academic project that detects malicious and phishing URLs with a Deep
            Learning model. It analyzes the text of a link only: the URL is never visited, opened or
            downloaded.
          </Text>
        </View>

        <Card icon="school-outline" title="Academic project">
          <Text style={styles.paragraph}>
            The goal is to turn an already trained neural network into a complete, responsive
            application that works in a web browser, on Android and on iOS, from a single codebase.
          </Text>
          {academic.map(([label, value]) => (
            <View key={label} style={styles.factRow}>
              <Text style={styles.factLabel}>{label}</Text>
              <Text style={styles.factValue}>{value}</Text>
            </View>
          ))}
        </Card>

        <View style={[styles.grid, { flexDirection: isMobile ? 'column' : 'row' }]}>
          <View style={styles.gridCell}>
            <Card icon="git-network-outline" title="Deep Learning model">
              {MODEL_FACTS.map(([label, value]) => (
                <View key={label} style={styles.factRow}>
                  <Text style={styles.factLabel}>{label}</Text>
                  <Text style={styles.factValue}>{value}</Text>
                </View>
              ))}
            </Card>
          </View>
          <View style={styles.gridCell}>
            <Card icon="list-outline" title="The 16 features">
              <Text style={styles.paragraph}>
                Simple measurements computed on the URL string, in the same order as during training:
              </Text>
              <View style={styles.chips}>
                {FEATURES.map((f) => (
                  <View key={f} style={styles.chip}>
                    <Text style={styles.chipText}>{f}</Text>
                  </View>
                ))}
              </View>
            </Card>
          </View>
        </View>

        <Card icon="swap-horizontal-outline" title="How a prediction is made">
          {PIPELINE.map((step, index) => (
            <View key={step} style={styles.stepRow}>
              <View style={styles.stepNumber}>
                <Text style={styles.stepNumberText}>{index + 1}</Text>
              </View>
              <Text style={styles.stepText}>{step}</Text>
            </View>
          ))}
        </Card>

        <Card icon="code-slash-outline" title="Technologies">
          <View style={[styles.techGrid, { flexDirection: isMobile ? 'column' : 'row' }]}>
            {TECHNOLOGIES.map((t) => (
              <View key={t.title} style={styles.tech}>
                <Ionicons name={t.icon} size={22} color={colors.primaryLight} />
                <Text style={styles.techTitle}>{t.title}</Text>
                <Text style={styles.techItems}>{t.items}</Text>
              </View>
            ))}
          </View>
        </Card>

        <View style={styles.limits}>
          <View style={styles.cardHeader}>
            <Ionicons name="warning-outline" size={22} color={colors.warning} />
            <Text accessibilityRole="header" style={styles.cardTitle}>
              Limitations
            </Text>
          </View>
          <Text style={styles.paragraph}>
            The model only sees the text of the URL, never the website itself. It can flag legitimate
            links that look unusual and miss malicious links that look ordinary. Its results come from
            patterns in its training data and must never be treated as proof that a link is safe or
            dangerous. Stay cautious with links you do not trust.
          </Text>
        </View>
      </View>
    </Screen>
  );
}

const styles = StyleSheet.create({
  container: { width: '100%', maxWidth: 900, alignSelf: 'center', gap: 20 },
  header: { gap: 10 },
  title: { color: colors.text, fontSize: 32, fontWeight: '900' },
  lead: { color: colors.textMuted, fontSize: 16, lineHeight: 25 },
  grid: { gap: 20 },
  gridCell: { flex: 1 },
  card: {
    gap: 12,
    padding: 20,
    borderRadius: radii.lg,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
  },
  cardHeader: { flexDirection: 'row', alignItems: 'center', gap: 10 },
  cardIcon: {
    width: 36,
    height: 36,
    borderRadius: radii.sm,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: colors.surfaceAlt,
  },
  cardTitle: { color: colors.text, fontSize: 19, fontWeight: '800' },
  paragraph: { color: colors.textMuted, fontSize: 15, lineHeight: 23 },
  factRow: { gap: 2 },
  factLabel: { color: colors.textFaint, fontSize: 12, fontWeight: '700', textTransform: 'uppercase', letterSpacing: 0.6 },
  factValue: { color: colors.text, fontSize: 15, lineHeight: 22 },
  chips: { flexDirection: 'row', flexWrap: 'wrap', gap: 6 },
  chip: {
    paddingVertical: 4,
    paddingHorizontal: 10,
    borderRadius: radii.pill,
    backgroundColor: colors.surfaceAlt,
  },
  chipText: { color: colors.primaryLight, fontSize: 12, fontWeight: '600' },
  stepRow: { flexDirection: 'row', alignItems: 'center', gap: 12 },
  stepNumber: {
    width: 28,
    height: 28,
    borderRadius: 14,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: colors.primary,
  },
  stepNumberText: { color: colors.white, fontSize: 13, fontWeight: '800' },
  stepText: { flex: 1, color: colors.text, fontSize: 15 },
  techGrid: { gap: 16 },
  tech: { flex: 1, gap: 6 },
  techTitle: { color: colors.text, fontSize: 16, fontWeight: '700' },
  techItems: { color: colors.textMuted, fontSize: 14, lineHeight: 21 },
  limits: {
    gap: 10,
    padding: 20,
    borderRadius: radii.lg,
    borderWidth: 1,
    borderColor: 'rgba(245, 158, 11, 0.35)',
    backgroundColor: 'rgba(245, 158, 11, 0.08)',
  },
});
'@

Write-File 'app\scan.tsx' @'
import { useLocalSearchParams } from 'expo-router';
import { useEffect, useRef, useState } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import Animated, { FadeInDown } from 'react-native-reanimated';
import { Ionicons } from '@expo/vector-icons';

import { Button } from '@/components/Button';
import { ResultCard } from '@/components/ResultCard';
import { Screen } from '@/components/Screen';
import { ScanLoader } from '@/components/ScanLoader';
import { UrlInput } from '@/components/UrlInput';
import { API_BASE_URL } from '@/constants/config';
import { colors, radii } from '@/constants/theme';
import { useScan } from '@/hooks/useScan';
import type { PredictionResult } from '@/services/api';
import { addHistoryEntry } from '@/services/historyStorage';
import { validateUrl } from '@/services/validateUrl';

export default function ScanScreen() {
  const [url, setUrl] = useState('');
  const [inputError, setInputError] = useState<string | null>(null);
  const { state, scan, reset } = useScan();
  const loading = state.status === 'loading';
  const { url: urlParam } = useLocalSearchParams<{ url?: string }>();
  const savedRef = useRef<PredictionResult | null>(null);

  // URL transmise par l'historique ("Scan this URL again") : pre-remplit le champ.
  useEffect(() => {
    if (typeof urlParam === 'string' && urlParam) {
      setUrl(urlParam);
      setInputError(null);
      reset();
    }
  }, [urlParam, reset]);

  // Enregistre chaque analyse reussie dans l'historique local (une seule fois par resultat).
  useEffect(() => {
    if (state.status === 'success' && savedRef.current !== state.result) {
      savedRef.current = state.result;
      addHistoryEntry(state.result);
    }
  }, [state]);

  const analyze = () => {
    if (loading) return;
    const error = validateUrl(url);
    setInputError(error);
    if (error) return;
    scan(url.trim());
  };

  const clear = () => {
    setUrl('');
    setInputError(null);
    reset();
  };

  const onChangeText = (text: string) => {
    setUrl(text);
    if (inputError) setInputError(null);
  };

  return (
    <Screen>
      <View style={styles.container}>
        <Animated.View entering={FadeInDown.duration(400)} style={styles.header}>
          <Text accessibilityRole="header" style={styles.title}>
            URL Scanner
          </Text>
          <Text style={styles.subtitle}>
            Paste a link to get the model's prediction. The URL is analyzed as text and is never visited.
          </Text>
        </Animated.View>

        <View style={styles.card}>
          <UrlInput
            value={url}
            onChangeText={onChangeText}
            onSubmit={analyze}
            error={inputError}
            editable={!loading}
          />
          <View style={styles.actions}>
            <Button
              label="Analyze"
              icon="search"
              onPress={analyze}
              loading={loading}
              style={styles.analyze}
              accessibilityHint="Sends the URL to the model for analysis"
            />
            <Button label="Clear" variant="secondary" onPress={clear} disabled={loading} />
          </View>
        </View>

        {loading ? <ScanLoader /> : null}

        {state.status === 'error' ? (
          <View style={styles.errorBox} accessibilityLiveRegion="assertive">
            <Ionicons name="cloud-offline-outline" size={22} color={colors.danger} />
            <View style={styles.errorTextWrap}>
              <Text style={styles.errorTitle}>
                {state.kind === 'validation' ? 'Invalid URL' : 'Analysis failed'}
              </Text>
              <Text style={styles.errorMessage}>{state.message}</Text>
              {state.kind === 'network' || state.kind === 'timeout' ? (
                <Text style={styles.errorHint}>Server address: {API_BASE_URL}</Text>
              ) : null}
            </View>
          </View>
        ) : null}

        {state.status === 'success' ? <ResultCard result={state.result} /> : null}
      </View>
    </Screen>
  );
}

const styles = StyleSheet.create({
  container: { width: '100%', maxWidth: 760, alignSelf: 'center', gap: 20 },
  header: { gap: 8 },
  title: { color: colors.text, fontSize: 32, fontWeight: '900' },
  subtitle: { color: colors.textMuted, fontSize: 16, lineHeight: 24 },
  card: {
    gap: 16,
    padding: 20,
    borderRadius: radii.lg,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
  },
  actions: { flexDirection: 'row', gap: 12, flexWrap: 'wrap' },
  analyze: { flexGrow: 1, flexBasis: 160 },
  errorBox: {
    flexDirection: 'row',
    gap: 12,
    alignItems: 'flex-start',
    padding: 16,
    borderRadius: radii.md,
    borderWidth: 1,
    borderColor: 'rgba(239, 68, 68, 0.5)',
    backgroundColor: colors.dangerBg,
  },
  errorTextWrap: { flex: 1, gap: 4 },
  errorTitle: { color: colors.text, fontSize: 16, fontWeight: '700' },
  errorMessage: { color: colors.textMuted, fontSize: 14, lineHeight: 21 },
  errorHint: { color: colors.textFaint, fontSize: 12, marginTop: 4 },
});
'@

Write-Host ""
Write-Host "Termine. Relancez : npx expo start -c" -ForegroundColor Green