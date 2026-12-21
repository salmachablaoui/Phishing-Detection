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
