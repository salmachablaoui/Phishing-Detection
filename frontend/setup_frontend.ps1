# PhishGuard - Phase 3 / etape 1 : cree ou remplace tous les fichiers du frontend.
# A lancer UNE fois, depuis le dossier frontend :
#   powershell -ExecutionPolicy Bypass -File .\setup_frontend.ps1
$ErrorActionPreference = 'Stop'

if (-not ((Test-Path 'package.json') -and (Test-Path 'app.json'))) {
    Write-Host "ERREUR : lancez ce script depuis le dossier 'frontend' (package.json introuvable)." -ForegroundColor Red
    exit 1
}

function Write-File($Path, $Content) {
    $full = Join-Path (Get-Location).Path $Path
    $dir = Split-Path $full -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    [System.IO.File]::WriteAllText($full, $Content + "`n", (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "  ecrit : $Path"
}

# Sauvegarde de l'ancien app.json (une seule fois)
if ((Test-Path 'app.json') -and -not (Test-Path 'app.json.bak')) { Copy-Item 'app.json' 'app.json.bak' }

# Suppression des fichiers d'exemple du template
Write-Host "Nettoyage du template..."
Remove-Item -LiteralPath 'app\(tabs)' -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath 'components\EditScreenInfo.tsx' -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath 'components\ExternalLink.tsx' -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath 'components\StyledText.tsx' -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath 'components\Themed.tsx' -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath 'components\useClientOnlyValue.ts' -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath 'components\useClientOnlyValue.web.ts' -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath 'components\useColorScheme.ts' -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath 'components\useColorScheme.web.ts' -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath 'constants\Colors.ts' -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath 'app\modal.tsx' -Force -ErrorAction SilentlyContinue

Write-Host "Creation des fichiers..."
Write-File 'constants\theme.ts' @'
/** Theme global PhishGuard : couleurs, espacements, rayons, breakpoints. */
export const colors = {
  bg: '#060E1F', // bleu marine profond
  bgTop: '#0C2048',
  surface: '#0F1E3D',
  surfaceAlt: '#152A55',
  border: '#22386A',
  primary: '#3B82F6',
  primaryLight: '#7FB0FF',
  accent: '#22D3EE',
  text: '#E8EFFF',
  textMuted: '#A5B6D6',
  textFaint: '#8296BC',
  safe: '#22C55E',
  safeBg: 'rgba(34, 197, 94, 0.12)',
  danger: '#EF4444',
  dangerBg: 'rgba(239, 68, 68, 0.12)',
  warning: '#F59E0B',
  white: '#FFFFFF',
} as const;

export const spacing = { xs: 4, sm: 8, md: 16, lg: 24, xl: 32, xxl: 56 } as const;

export const radii = { sm: 8, md: 14, lg: 20, pill: 999 } as const;

export const breakpoints = { tablet: 768, desktop: 1100 } as const;

export const layout = { maxWidth: 1100, minTouch: 48 } as const;
'@

Write-File 'hooks\useBreakpoint.ts' @'
import { useWindowDimensions } from 'react-native';

import { breakpoints } from '@/constants/theme';

/** Renvoie la categorie d'ecran courante (mobile / tablette / bureau). */
export function useBreakpoint() {
  const { width } = useWindowDimensions();
  return {
    width,
    isMobile: width < breakpoints.tablet,
    isTablet: width >= breakpoints.tablet && width < breakpoints.desktop,
    isDesktop: width >= breakpoints.desktop,
  };
}
'@

Write-File 'components\Logo.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import { StyleSheet, Text, View } from 'react-native';

import { colors } from '@/constants/theme';

type Props = { size?: number };

export function Logo({ size = 26 }: Props) {
  return (
    <View style={styles.row} accessible accessibilityRole="header" accessibilityLabel="PhishGuard">
      <Ionicons name="shield-checkmark" size={size} color={colors.accent} />
      <Text style={[styles.text, { fontSize: size * 0.85 }]}>
        Phish<Text style={styles.accent}>Guard</Text>
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  row: { flexDirection: 'row', alignItems: 'center', gap: 8 },
  text: { color: colors.text, fontWeight: '800', letterSpacing: 0.3 },
  accent: { color: colors.accent },
});
'@

Write-File 'components\Button.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import type { ComponentProps } from 'react';
import { ActivityIndicator, Pressable, StyleProp, StyleSheet, Text, ViewStyle } from 'react-native';

import { colors, layout, radii } from '@/constants/theme';

type IconName = ComponentProps<typeof Ionicons>['name'];

type Props = {
  label: string;
  onPress: () => void;
  variant?: 'primary' | 'secondary';
  icon?: IconName;
  disabled?: boolean;
  loading?: boolean;
  style?: StyleProp<ViewStyle>;
  accessibilityHint?: string;
};

export function Button({
  label,
  onPress,
  variant = 'primary',
  icon,
  disabled = false,
  loading = false,
  style,
  accessibilityHint,
}: Props) {
  const isPrimary = variant === 'primary';
  const inactive = disabled || loading;
  const textColor = isPrimary ? colors.white : colors.primaryLight;

  return (
    <Pressable
      onPress={onPress}
      disabled={inactive}
      accessibilityRole="button"
      accessibilityLabel={label}
      accessibilityHint={accessibilityHint}
      accessibilityState={{ disabled: inactive, busy: loading }}
      style={(state) => {
        const hovered = (state as { hovered?: boolean }).hovered === true;
        return [
          styles.base,
          isPrimary ? styles.primary : styles.secondary,
          isPrimary && hovered && styles.primaryHover,
          !isPrimary && hovered && styles.secondaryHover,
          state.pressed && styles.pressed,
          inactive && styles.disabled,
          style,
        ];
      }}>
      {loading ? (
        <ActivityIndicator color={textColor} />
      ) : (
        <>
          {icon ? <Ionicons name={icon} size={20} color={textColor} /> : null}
          <Text style={[styles.label, { color: textColor }]}>{label}</Text>
        </>
      )}
    </Pressable>
  );
}

const styles = StyleSheet.create({
  base: {
    minHeight: layout.minTouch,
    paddingHorizontal: 24,
    borderRadius: radii.md,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 10,
  },
  primary: {
    backgroundColor: colors.primary,
    boxShadow: '0 8px 24px rgba(59, 130, 246, 0.35)',
  },
  primaryHover: { backgroundColor: '#5594FF' },
  secondary: {
    backgroundColor: 'transparent',
    borderWidth: 1,
    borderColor: colors.border,
  },
  secondaryHover: { backgroundColor: colors.surface },
  pressed: { transform: [{ scale: 0.98 }], opacity: 0.92 },
  disabled: { opacity: 0.55 },
  label: { fontSize: 16, fontWeight: '700' },
});
'@

Write-File 'components\Screen.tsx' @'
import type { ReactNode } from 'react';
import { ScrollView, StyleSheet, View } from 'react-native';

import { layout } from '@/constants/theme';
import { useBreakpoint } from '@/hooks/useBreakpoint';

/** Conteneur d'ecran : defilement, marges adaptatives et largeur maximale centree. */
export function Screen({ children }: { children: ReactNode }) {
  const { isMobile } = useBreakpoint();
  return (
    <ScrollView
      style={styles.scroll}
      keyboardShouldPersistTaps="handled"
      showsVerticalScrollIndicator={false}
      contentContainerStyle={{
        alignItems: 'center',
        paddingVertical: isMobile ? 20 : 40,
        paddingHorizontal: isMobile ? 16 : 32,
      }}>
      <View style={styles.inner}>{children}</View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  scroll: { flex: 1 },
  inner: { width: '100%', maxWidth: layout.maxWidth },
});
'@

Write-File 'components\ShieldVisual.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import { StyleSheet, View } from 'react-native';

import { colors } from '@/constants/theme';

/** Illustration decorative : bouclier entoure de cercles concentriques. */
export function ShieldVisual({ size = 240 }: { size?: number }) {
  const ring = (ratio: number, opacity: number) => ({
    width: size * ratio,
    height: size * ratio,
    borderRadius: (size * ratio) / 2,
    borderColor: `rgba(34, 211, 238, ${opacity})`,
  });
  return (
    <View
      style={[styles.wrap, { width: size, height: size }]}
      accessibilityElementsHidden
      importantForAccessibility="no-hide-descendants">
      <View style={[styles.ring, ring(1, 0.12)]} />
      <View style={[styles.ring, ring(0.78, 0.22)]} />
      <View style={[styles.ring, ring(0.56, 0.38)]} />
      <View
        style={[
          styles.core,
          { width: size * 0.4, height: size * 0.4, borderRadius: size * 0.1 },
        ]}>
        <Ionicons name="shield-checkmark" size={size * 0.24} color={colors.accent} />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  wrap: { alignItems: 'center', justifyContent: 'center' },
  ring: { position: 'absolute', borderWidth: 1.5 },
  core: {
    backgroundColor: colors.surfaceAlt,
    borderWidth: 1,
    borderColor: colors.border,
    alignItems: 'center',
    justifyContent: 'center',
    boxShadow: '0 0 48px rgba(34, 211, 238, 0.35)',
  },
});
'@

Write-File 'components\NavBar.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import { Link, usePathname, type Href } from 'expo-router';
import type { ComponentProps } from 'react';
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
            {ITEMS.map((item) => {
              const active = isActive(item);
              return (
                <Link key={item.path} href={item.href} asChild>
                  <Pressable
                    accessibilityRole="tab"
                    accessibilityLabel={item.label}
                    accessibilityState={{ selected: active }}
                    style={(state) => {
                      const hovered = (state as { hovered?: boolean }).hovered === true;
                      return [
                        styles.link,
                        (active || hovered) && styles.linkActive,
                      ];
                    }}>
                    <Ionicons
                      name={active ? item.iconActive : item.icon}
                      size={18}
                      color={active ? colors.primaryLight : colors.textMuted}
                    />
                    <Text style={[styles.linkText, active && styles.linkTextActive]}>
                      {item.label}
                    </Text>
                  </Pressable>
                </Link>
              );
            })}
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

Write-File 'components\AppShell.tsx' @'
import { LinearGradient } from 'expo-linear-gradient';
import type { ReactNode } from 'react';
import { StyleSheet, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { BottomBar, TopBar } from '@/components/NavBar';
import { colors } from '@/constants/theme';
import { useBreakpoint } from '@/hooks/useBreakpoint';

/** Cadre commun a tous les ecrans : fond degrade + navigation responsive. */
export function AppShell({ children }: { children: ReactNode }) {
  const { isMobile } = useBreakpoint();
  const insets = useSafeAreaInsets();

  return (
    <View style={[styles.root, { paddingTop: insets.top }]}>
      <LinearGradient
        colors={[colors.bgTop, colors.bg]}
        style={StyleSheet.absoluteFill}
        pointerEvents="none"
      />
      <TopBar />
      <View style={styles.content}>{children}</View>
      {isMobile && <BottomBar />}
    </View>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: colors.bg },
  content: { flex: 1 },
});
'@

Write-File 'app\_layout.tsx' @'
import { Slot } from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import { SafeAreaProvider } from 'react-native-safe-area-context';

import { AppShell } from '@/components/AppShell';

export { ErrorBoundary } from 'expo-router';

export default function RootLayout() {
  return (
    <SafeAreaProvider>
      <StatusBar style="light" />
      <AppShell>
        <Slot />
      </AppShell>
    </SafeAreaProvider>
  );
}
'@

Write-File 'app\index.tsx' @'
import { Ionicons } from '@expo/vector-icons';
import { useRouter } from 'expo-router';
import type { ComponentProps } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import Animated, { FadeInDown } from 'react-native-reanimated';

import { Button } from '@/components/Button';
import { Screen } from '@/components/Screen';
import { ShieldVisual } from '@/components/ShieldVisual';
import { colors, radii } from '@/constants/theme';
import { useBreakpoint } from '@/hooks/useBreakpoint';

type IconName = ComponentProps<typeof Ionicons>['name'];

const BADGES: { icon: IconName; label: string }[] = [
  { icon: 'eye-off-outline', label: 'The link is never opened' },
  { icon: 'hardware-chip-outline', label: 'Deep Learning model (MLP)' },
  { icon: 'list-outline', label: '16 URL features' },
];

const STEPS: { icon: IconName; title: string; text: string }[] = [
  {
    icon: 'link-outline',
    title: '1. Paste a URL',
    text: 'Enter or paste the link you want to check. It is only read as text.',
  },
  {
    icon: 'analytics-outline',
    title: '2. Features are extracted',
    text: 'PhishGuard measures 16 characteristics of the URL string: lengths, special characters, counts...',
  },
  {
    icon: 'hardware-chip-outline',
    title: '3. The model predicts',
    text: 'A neural network trained on thousands of URLs returns the probability that the link is malicious.',
  },
];

export default function LandingScreen() {
  const router = useRouter();
  const { isMobile, isDesktop } = useBreakpoint();

  return (
    <Screen>
      {/* Hero */}
      <View style={[styles.hero, { flexDirection: isMobile ? 'column' : 'row' }]}>
        <Animated.View
          entering={FadeInDown.duration(500)}
          style={[styles.heroText, { alignItems: isMobile ? 'center' : 'flex-start' }]}>
          <Text
            accessibilityRole="header"
            style={[
              styles.title,
              { fontSize: isMobile ? 38 : isDesktop ? 60 : 50, textAlign: isMobile ? 'center' : 'left' },
            ]}>
            Phish<Text style={styles.titleAccent}>Guard</Text>
          </Text>
          <Text style={[styles.tagline, { textAlign: isMobile ? 'center' : 'left' }]}>
            AI-powered detection of malicious and phishing URLs
          </Text>
          <Text style={[styles.description, { textAlign: isMobile ? 'center' : 'left' }]}>
            Paste a link and get an instant, model-based assessment. PhishGuard analyzes the text of
            the URL only, so nothing is ever visited or downloaded.
          </Text>

          <View style={[styles.actions, { flexDirection: isMobile ? 'column' : 'row' }]}>
            <Button
              label="Scan a URL"
              icon="scan"
              onPress={() => router.push('/scan')}
              accessibilityHint="Opens the URL scanner"
              style={isMobile ? styles.fullWidth : undefined}
            />
            <Button
              label="About the project"
              variant="secondary"
              onPress={() => router.push('/about')}
              style={isMobile ? styles.fullWidth : undefined}
            />
          </View>

          <View style={[styles.badges, { justifyContent: isMobile ? 'center' : 'flex-start' }]}>
            {BADGES.map((b) => (
              <View key={b.label} style={styles.badge}>
                <Ionicons name={b.icon} size={16} color={colors.accent} />
                <Text style={styles.badgeText}>{b.label}</Text>
              </View>
            ))}
          </View>
        </Animated.View>

        <Animated.View entering={FadeInDown.duration(600).delay(150)} style={styles.heroVisual}>
          <ShieldVisual size={isMobile ? 200 : isDesktop ? 320 : 260} />
        </Animated.View>
      </View>

      {/* Comment ca marche */}
      <Animated.View entering={FadeInDown.duration(600).delay(250)}>
        <Text accessibilityRole="header" style={styles.sectionTitle}>
          How it works
        </Text>
        <View style={[styles.steps, { flexDirection: isMobile ? 'column' : 'row' }]}>
          {STEPS.map((s) => (
            <View key={s.title} style={styles.step}>
              <View style={styles.stepIcon}>
                <Ionicons name={s.icon} size={24} color={colors.accent} />
              </View>
              <Text style={styles.stepTitle}>{s.title}</Text>
              <Text style={styles.stepText}>{s.text}</Text>
            </View>
          ))}
        </View>

        <View style={styles.notice}>
          <Ionicons name="information-circle" size={22} color={colors.warning} />
          <Text style={styles.noticeText}>
            The result is a prediction made by a model, not a guarantee. Never treat it as proof
            that a link is safe, and stay cautious with links you do not trust.
          </Text>
        </View>
      </Animated.View>
    </Screen>
  );
}

const styles = StyleSheet.create({
  hero: { alignItems: 'center', justifyContent: 'space-between', gap: 32, paddingVertical: 16 },
  heroText: { flex: 1, gap: 16 },
  heroVisual: { alignItems: 'center', justifyContent: 'center' },
  title: { color: colors.text, fontWeight: '900', letterSpacing: 0.5 },
  titleAccent: { color: colors.accent },
  tagline: { color: colors.primaryLight, fontSize: 20, fontWeight: '700' },
  description: { color: colors.textMuted, fontSize: 16, lineHeight: 25, maxWidth: 560 },
  actions: { gap: 12, marginTop: 8, alignSelf: 'stretch' },
  fullWidth: { alignSelf: 'stretch' },
  badges: { flexDirection: 'row', flexWrap: 'wrap', gap: 8, marginTop: 8 },
  badge: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    paddingVertical: 6,
    paddingHorizontal: 12,
    borderRadius: radii.pill,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
  },
  badgeText: { color: colors.textMuted, fontSize: 13, fontWeight: '600' },
  sectionTitle: {
    color: colors.text,
    fontSize: 26,
    fontWeight: '800',
    marginTop: 40,
    marginBottom: 16,
  },
  steps: { gap: 16 },
  step: {
    flex: 1,
    padding: 20,
    gap: 8,
    borderRadius: radii.lg,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
  },
  stepIcon: {
    width: 44,
    height: 44,
    borderRadius: radii.md,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: colors.surfaceAlt,
  },
  stepTitle: { color: colors.text, fontSize: 18, fontWeight: '700' },
  stepText: { color: colors.textMuted, fontSize: 15, lineHeight: 22 },
  notice: {
    flexDirection: 'row',
    gap: 12,
    alignItems: 'flex-start',
    marginTop: 20,
    padding: 16,
    borderRadius: radii.md,
    borderWidth: 1,
    borderColor: 'rgba(245, 158, 11, 0.35)',
    backgroundColor: 'rgba(245, 158, 11, 0.08)',
  },
  noticeText: { flex: 1, color: colors.textMuted, fontSize: 14, lineHeight: 21 },
});
'@

Write-File 'app\scan.tsx' @'
import { Text } from 'react-native';

import { Screen } from '@/components/Screen';
import { colors } from '@/constants/theme';

export default function ScanScreen() {
  return (
    <Screen>
      <Text accessibilityRole="header" style={{ color: colors.text, fontSize: 28, fontWeight: '800' }}>
        Scan
      </Text>
      <Text style={{ color: colors.textMuted, fontSize: 16, marginTop: 8 }}>
        This screen is built in the next steps.
      </Text>
    </Screen>
  );
}
'@

Write-File 'app\history.tsx' @'
import { Text } from 'react-native';

import { Screen } from '@/components/Screen';
import { colors } from '@/constants/theme';

export default function HistoryScreen() {
  return (
    <Screen>
      <Text accessibilityRole="header" style={{ color: colors.text, fontSize: 28, fontWeight: '800' }}>
        History
      </Text>
      <Text style={{ color: colors.textMuted, fontSize: 16, marginTop: 8 }}>
        This screen is built in the next steps.
      </Text>
    </Screen>
  );
}
'@

Write-File 'app\about.tsx' @'
import { Text } from 'react-native';

import { Screen } from '@/components/Screen';
import { colors } from '@/constants/theme';

export default function AboutScreen() {
  return (
    <Screen>
      <Text accessibilityRole="header" style={{ color: colors.text, fontSize: 28, fontWeight: '800' }}>
        About
      </Text>
      <Text style={{ color: colors.textMuted, fontSize: 16, marginTop: 8 }}>
        This screen is built in the next steps.
      </Text>
    </Screen>
  );
}
'@

Write-File 'app\+not-found.tsx' @'
import { Link } from 'expo-router';
import { StyleSheet, Text, View } from 'react-native';

import { colors } from '@/constants/theme';

export default function NotFoundScreen() {
  return (
    <View style={styles.container}>
      <Text style={styles.title}>This screen doesn't exist.</Text>
      <Link href="/" style={styles.link}>
        Go to the home screen
      </Link>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: 20 },
  title: { color: colors.text, fontSize: 20, fontWeight: '700' },
  link: { marginTop: 16, paddingVertical: 12, color: colors.primaryLight, fontSize: 16 },
});
'@

Write-File 'app\+html.tsx' @'
import { ScrollViewStyleReset } from 'expo-router/html';
import type { ReactNode } from 'react';

// This file is web-only and used to configure the root HTML for every
// web page during static rendering.
// The contents of this function only run in Node.js environments and
// do not have access to the DOM or browser APIs.
export default function Root({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <head>
        <meta charSet="utf-8" />
        <meta httpEquiv="X-UA-Compatible" content="IE=edge" />
        <meta name="viewport" content="width=device-width, initial-scale=1, shrink-to-fit=no" />

        {/*
          Disable body scrolling on web. This makes ScrollView components work closer to how they do on native.
          However, body scrolling is often nice to have for mobile web. If you want to enable it, remove this line.
        */}
        <ScrollViewStyleReset />

        {/* Using raw CSS styles as an escape-hatch to ensure the background color never flickers in dark-mode. */}
        <style dangerouslySetInnerHTML={{ __html: responsiveBackground }} />
        {/* Add any additional <head> elements that you want globally available on web... */}
      </head>
      <body>{children}</body>
    </html>
  );
}

const responsiveBackground = `
body {
  background-color: #060E1F;
}`;
'@

Write-File 'app.json' @'
{
  "expo": {
    "name": "PhishGuard",
    "slug": "phishguard",
    "version": "1.0.0",
    "orientation": "portrait",
    "icon": "./assets/images/icon.png",
    "scheme": "phishguard",
    "userInterfaceStyle": "dark",
    "ios": {
      "supportsTablet": true
    },
    "android": {
      "adaptiveIcon": {
        "backgroundColor": "#E6F4FE",
        "foregroundImage": "./assets/images/android-icon-foreground.png",
        "backgroundImage": "./assets/images/android-icon-background.png",
        "monochromeImage": "./assets/images/android-icon-monochrome.png"
      },
      "predictiveBackGestureEnabled": false
    },
    "web": {
      "bundler": "metro",
      "output": "single",
      "favicon": "./assets/images/favicon.png"
    },
    "plugins": [
      "expo-router",
      [
        "expo-splash-screen",
        {
          "image": "./assets/images/splash-icon.png",
          "resizeMode": "contain",
          "backgroundColor": "#060E1F"
        }
      ]
    ],
    "experiments": {
      "typedRoutes": true
    }
  }
}
'@

Write-Host ""
Write-Host "Termine. Lancez maintenant : npx expo start -c" -ForegroundColor Green