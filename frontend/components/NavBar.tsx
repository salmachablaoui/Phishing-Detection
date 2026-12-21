import { Ionicons } from '@expo/vector-icons';
import { Link, usePathname, useRouter, type Href } from 'expo-router';
import { useState, type ComponentProps } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

import { Logo } from '@/components/Logo';
import { colors, layout, radii } from '@/constants/theme';
import { useBreakpoint } from '@/hooks/useBreakpoint';

type IconName = ComponentProps<typeof Ionicons>['name'];

type NavItem = { href: Href; path: string; label: string; icon: IconName; iconActive: IconName };

const ITEMS: NavItem[] = [
  { href: '/', path: '/', label: 'Home', icon: 'home-outline', iconActive: 'home' },
  { href: '/scan', path: '/scan', label: 'Scan', icon: 'scan-outline', iconActive: 'scan' },
  { href: '/history', path: '/history', label: 'History', icon: 'time-outline', iconActive: 'time' },
  {
    href: '/about',
    path: '/about',
    label: 'About',
    icon: 'information-circle-outline',
    iconActive: 'information-circle',
  },
];

function useIsActive() {
  const pathname = usePathname();
  return (item: NavItem) =>
    item.path === '/' ? pathname === '/' : pathname.startsWith(item.path);
}

/**
 * Lien de la barre du haut. On n'utilise pas <Link asChild> ici : son composant Slot
 * fusionne les styles par simple copie d'objet, ce qui supprime un style "fonction" ou "tableau".
 */
function TopLink({ item, active }: { item: NavItem; active: boolean }) {
  const router = useRouter();
  const [hovered, setHovered] = useState(false);

  return (
    <Pressable
      onPress={() => router.navigate(item.href)}
      onHoverIn={() => setHovered(true)}
      onHoverOut={() => setHovered(false)}
      accessibilityRole="tab"
      accessibilityLabel={item.label}
      accessibilityState={{ selected: active }}
      style={[styles.link, (active || hovered) && styles.linkActive]}>
      <Ionicons
        name={active ? item.iconActive : item.icon}
        size={18}
        color={active ? colors.primaryLight : colors.textMuted}
      />
      <Text style={[styles.linkText, active && styles.linkTextActive]}>{item.label}</Text>
    </Pressable>
  );
}

/** Barre superieure : logo + (sur tablette/bureau) liens de navigation. */
export function TopBar() {
  const { isMobile } = useBreakpoint();
  const isActive = useIsActive();

  return (
    <View style={styles.topBar}>
      <View style={styles.topInner}>
        <Link href="/" accessibilityLabel="PhishGuard, go to home">
          <Logo />
        </Link>
        {!isMobile && (
          <View style={styles.links} accessibilityRole="tablist">
            {ITEMS.map((item) => (
              <TopLink key={item.path} item={item} active={isActive(item)} />
            ))}
          </View>
        )}
      </View>
    </View>
  );
}

/** Barre de navigation en bas (mobile uniquement). */
export function BottomBar() {
  const insets = useSafeAreaInsets();
  const isActive = useIsActive();

  return (
    <View
      style={[styles.bottomBar, { paddingBottom: Math.max(insets.bottom, 8) }]}
      accessibilityRole="tablist">
      {ITEMS.map((item) => {
        const active = isActive(item);
        return (
          <Link key={item.path} href={item.href} asChild>
            <Pressable
              accessibilityRole="tab"
              accessibilityLabel={item.label}
              accessibilityState={{ selected: active }}
              style={styles.tab}>
              <Ionicons
                name={active ? item.iconActive : item.icon}
                size={24}
                color={active ? colors.accent : colors.textFaint}
              />
              <Text style={[styles.tabText, active && styles.tabTextActive]}>{item.label}</Text>
            </Pressable>
          </Link>
        );
      })}
    </View>
  );
}

const styles = StyleSheet.create({
  topBar: {
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
    backgroundColor: 'rgba(6, 14, 31, 0.85)',
    alignItems: 'center',
    paddingHorizontal: 16,
  },
  topInner: {
    width: '100%',
    maxWidth: layout.maxWidth,
    minHeight: 60,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  links: { flexDirection: 'row', gap: 4 },
  link: {
    minHeight: 40,
    paddingHorizontal: 14,
    borderRadius: radii.pill,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  linkActive: { backgroundColor: colors.surfaceAlt },
  linkText: { color: colors.textMuted, fontSize: 15, fontWeight: '600' },
  linkTextActive: { color: colors.primaryLight },
  bottomBar: {
    flexDirection: 'row',
    borderTopWidth: 1,
    borderTopColor: colors.border,
    backgroundColor: colors.bg,
    paddingTop: 8,
  },
  tab: {
    flex: 1,
    minHeight: layout.minTouch,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 2,
  },
  tabText: { color: colors.textFaint, fontSize: 12, fontWeight: '600' },
  tabTextActive: { color: colors.accent },
});
