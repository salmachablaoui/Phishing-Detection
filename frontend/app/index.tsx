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
