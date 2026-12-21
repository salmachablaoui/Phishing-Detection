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
