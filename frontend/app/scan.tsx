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
