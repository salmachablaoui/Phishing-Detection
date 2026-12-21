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
