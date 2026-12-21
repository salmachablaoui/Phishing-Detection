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
