# PhishGuard - Phase 3 / etape 2 : scanner d'URL, chargement, carte de resultat + integration API.
# A lancer UNE fois, depuis le dossier frontend :
#   powershell -ExecutionPolicy Bypass -File .\setup_scanner.ps1
$ErrorActionPreference = 'Stop'

if (-not ((Test-Path 'package.json') -and (Test-Path 'app\_layout.tsx'))) {
    Write-Host "ERREUR : lancez ce script depuis le dossier 'frontend' (etape 1 deja appliquee)." -ForegroundColor Red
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
Write-File 'components\NavBar.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import { Link, usePathname, useRouter, type Href } from 'expo-router';
import { useState, type ComponentProps } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { Logo } from '@/components/Logo';
import { colors, layout, radii } from '@/constants/theme';
import { useBreakpoint } from '@/hooks/useBreakpoint';

type IconName = ComponentProps<typeof Ionicons>['name'];

type NavItem = { href: Href; path: string; label: string; icon: IconName; iconActive: IconName };

const ITEMS: NavItem[] = [
  { href: '/', path: '/', label: 'Home', icon: 'home-outline', iconActive: 'home' },
  { href: '/scan', path: '/scan', label: 'Scan', icon: 'scan-outline', iconActive: 'scan' },
  { href: '/history', path: '/history', label: 'History', icon: 'time-outline', iconActive: 'time' },
  {
    href: '/about',
    path: '/about',
    label: 'About',
    icon: 'information-circle-outline',
    iconActive: 'information-circle',
  },
];

function useIsActive() {
  const pathname = usePathname();
  return (item: NavItem) =>
    item.path === '/' ? pathname === '/' : pathname.startsWith(item.path);
}

/**
 * Lien de la barre du haut. On n'utilise pas <Link asChild> ici : son composant Slot
 * fusionne les styles par simple copie d'objet, ce qui supprime un style "fonction" ou "tableau".
 */
function TopLink({ item, active }: { item: NavItem; active: boolean }) {
  const router = useRouter();
  const [hovered, setHovered] = useState(false);

  return (
    <Pressable
      onPress={() => router.navigate(item.href)}
      onHoverIn={() => setHovered(true)}
      onHoverOut={() => setHovered(false)}
      accessibilityRole="tab"
      accessibilityLabel={item.label}
      accessibilityState={{ selected: active }}
      style={[styles.link, (active || hovered) && styles.linkActive]}>
      <Ionicons
        name={active ? item.iconActive : item.icon}
        size={18}
        color={active ? colors.primaryLight : colors.textMuted}
      />
      <Text style={[styles.linkText, active && styles.linkTextActive]}>{item.label}</Text>
    </Pressable>
  );
}

/** Barre superieure : logo + (sur tablette/bureau) liens de navigation. */
export function TopBar() {
  const { isMobile } = useBreakpoint();
  const isActive = useIsActive();

  return (
    <View style={styles.topBar}>
      <View style={styles.topInner}>
        <Link href="/" accessibilityLabel="PhishGuard, go to home">
          <Logo />
        </Link>
        {!isMobile && (
          <View style={styles.links} accessibilityRole="tablist">
            {ITEMS.map((item) => (
              <TopLink key={item.path} item={item} active={isActive(item)} />
            ))}
          </View>
        )}
      </View>
    </View>
  );
}

/** Barre de navigation en bas (mobile uniquement). */
export function BottomBar() {
  const insets = useSafeAreaInsets();
  const isActive = useIsActive();

  return (
    <View
      style={[styles.bottomBar, { paddingBottom: Math.max(insets.bottom, 8) }]}
      accessibilityRole="tablist">
      {ITEMS.map((item) => {
        const active = isActive(item);
        return (
          <Link key={item.path} href={item.href} asChild>
            <Pressable
              accessibilityRole="tab"
              accessibilityLabel={item.label}
              accessibilityState={{ selected: active }}
              style={styles.tab}>
              <Ionicons
                name={active ? item.iconActive : item.icon}
                size={24}
                color={active ? colors.accent : colors.textFaint}
              />
              <Text style={[styles.tabText, active && styles.tabTextActive]}>{item.label}</Text>
            </Pressable>
          </Link>
        );
      })}
    </View>
  );
}

const styles = StyleSheet.create({
  topBar: {
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
    backgroundColor: 'rgba(6, 14, 31, 0.85)',
    alignItems: 'center',
    paddingHorizontal: 16,
  },
  topInner: {
    width: '100%',
    maxWidth: layout.maxWidth,
    minHeight: 60,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  links: { flexDirection: 'row', gap: 4 },
  link: {
    minHeight: 40,
    paddingHorizontal: 14,
    borderRadius: radii.pill,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  linkActive: { backgroundColor: colors.surfaceAlt },
  linkText: { color: colors.textMuted, fontSize: 15, fontWeight: '600' },
  linkTextActive: { color: colors.primaryLight },
  bottomBar: {
    flexDirection: 'row',
    borderTopWidth: 1,
    borderTopColor: colors.border,
    backgroundColor: colors.bg,
    paddingTop: 8,
  },
  tab: {
    flex: 1,
    minHeight: layout.minTouch,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 2,
  },
  tabText: { color: colors.textFaint, fontSize: 12, fontWeight: '600' },
  tabTextActive: { color: colors.accent },
});
'@

Write-File 'constants\config.ts' @'
import Constants from 'expo-constants';
import { Platform } from 'react-native';

const API_PORT = 8000;

/**
 * Adresse du backend FastAPI.
 * - Variable EXPO_PUBLIC_API_URL si elle est definie (ex. URL de production ou tunnel).
 * - Web : meme machine que la page (localhost).
 * - Expo Go : adresse IP du PC deduite de celle du serveur Metro, port 8000.
 */
function resolveApiBaseUrl(): string {
  const fromEnv = process.env.EXPO_PUBLIC_API_URL;
  if (fromEnv) return fromEnv.replace(/\/+$/, '');

  if (Platform.OS === 'web') {
    const host = typeof window !== 'undefined' ? window.location.hostname : 'localhost';
    return `http://${host}:${API_PORT}`;
  }

  const metroHost = Constants.expoConfig?.hostUri?.split(':')[0];
  return `http://${metroHost ?? 'localhost'}:${API_PORT}`;
}

export const API_BASE_URL = resolveApiBaseUrl();
export const REQUEST_TIMEOUT_MS = 15000;
'@

Write-File 'services\validateUrl.ts' @'
export const MAX_URL_LENGTH = 2048;

/**
 * Validation cote client (memes regles que le backend).
 * Retourne un message d'erreur, ou null si l'URL est acceptable.
 */
export function validateUrl(raw: string): string | null {
  const value = raw.trim();
  if (!value) return 'Please enter a URL.';
  if (value.length > MAX_URL_LENGTH) return `The URL is too long (maximum ${MAX_URL_LENGTH} characters).`;
  if (/\s/.test(value)) return 'The URL must not contain spaces.';
  if (!/^https?:\/\//i.test(value)) return 'The URL must start with http:// or https://';
  if (!/^https?:\/\/[^/?#]+/i.test(value)) return 'The URL must contain a domain name.';
  return null;
}
'@

Write-File 'services\api.ts' @'
import { API_BASE_URL, REQUEST_TIMEOUT_MS } from '@/constants/config';

export type PredictionResult = {
  url: string;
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

Write-File 'hooks\useScan.ts' @'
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
'@

Write-File 'components\ScanLoader.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import { useEffect } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import Animated, {
  Easing,
  useAnimatedStyle,
  useSharedValue,
  withRepeat,
  withTiming,
} from 'react-native-reanimated';

import { colors, radii } from '@/constants/theme';

/** Animation de chargement : ondes qui se propagent autour d'un bouclier. */
export function ScanLoader() {
  const progress = useSharedValue(0);

  useEffect(() => {
    progress.value = withRepeat(withTiming(1, { duration: 1400, easing: Easing.out(Easing.quad) }), -1, false);
  }, [progress]);

  const waveStyle = useAnimatedStyle(() => ({
    opacity: 0.6 * (1 - progress.value),
    transform: [{ scale: 1 + progress.value * 0.9 }],
  }));

  return (
    <View
      style={styles.card}
      accessibilityRole="progressbar"
      accessibilityLabel="Analyzing the URL"
      accessibilityLiveRegion="polite">
      <View style={styles.visual}>
        <Animated.View style={[styles.wave, waveStyle]} />
        <View style={styles.core}>
          <Ionicons name="shield-half" size={30} color={colors.accent} />
        </View>
      </View>
      <Text style={styles.title}>Analyzing the URL...</Text>
      <Text style={styles.text}>Extracting features and running the model. The link is not opened.</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  card: {
    alignItems: 'center',
    gap: 8,
    padding: 28,
    borderRadius: radii.lg,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
  },
  visual: { width: 100, height: 100, alignItems: 'center', justifyContent: 'center', marginBottom: 8 },
  wave: {
    position: 'absolute',
    width: 64,
    height: 64,
    borderRadius: 32,
    borderWidth: 2,
    borderColor: colors.accent,
  },
  core: {
    width: 64,
    height: 64,
    borderRadius: 32,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: colors.surfaceAlt,
    borderWidth: 1,
    borderColor: colors.border,
  },
  title: { color: colors.text, fontSize: 18, fontWeight: '700' },
  text: { color: colors.textMuted, fontSize: 14, textAlign: 'center' },
});
'@

Write-File 'components\UrlInput.tsx' @'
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
          placeholder="https://example.com/login"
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

Write-File 'components\ResultCard.tsx' @'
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

Write-File 'app\scan.tsx' @'
import { useState } from 'react';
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
import { validateUrl } from '@/services/validateUrl';

export default function ScanScreen() {
  const [url, setUrl] = useState('');
  const [inputError, setInputError] = useState<string | null>(null);
  const { state, scan, reset } = useScan();
  const loading = state.status === 'loading';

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