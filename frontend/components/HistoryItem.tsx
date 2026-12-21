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
