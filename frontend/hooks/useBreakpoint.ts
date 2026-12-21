import { useWindowDimensions } from 'react-native';

import { breakpoints } from '@/constants/theme';

/** Renvoie la categorie d'ecran courante (mobile / tablette / bureau). */
export function useBreakpoint() {
  const { width } = useWindowDimensions();
  return {
    width,
    isMobile: width < breakpoints.tablet,
    isTablet: width >= breakpoints.tablet && width < breakpoints.desktop,
    isDesktop: width >= breakpoints.desktop,
  };
}
