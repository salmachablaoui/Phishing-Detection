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
