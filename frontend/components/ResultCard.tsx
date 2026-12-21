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
