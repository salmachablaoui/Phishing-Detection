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
