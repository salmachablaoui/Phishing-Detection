import type { ReactNode } from 'react';
import { ScrollView, StyleSheet, View } from 'react-native';

import { layout } from '@/constants/theme';
import { useBreakpoint } from '@/hooks/useBreakpoint';

/** Conteneur d'ecran : defilement, marges adaptatives et largeur maximale centree. */
export function Screen({ children }: { children: ReactNode }) {
  const { isMobile } = useBreakpoint();
  return (
    <ScrollView
      style={styles.scroll}
      keyboardShouldPersistTaps="handled"
      showsVerticalScrollIndicator={false}
      contentContainerStyle={{
        alignItems: 'center',
        paddingVertical: isMobile ? 20 : 40,
        paddingHorizontal: isMobile ? 16 : 32,
      }}>
      <View style={styles.inner}>{children}</View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  scroll: { flex: 1 },
  inner: { width: '100%', maxWidth: layout.maxWidth },
});
