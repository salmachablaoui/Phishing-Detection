import { useEffect, useState } from 'react';

import {
  clearHistory,
  loadHistory,
  removeHistoryEntry,
  subscribeHistory,
  type HistoryEntry,
} from '@/services/historyStorage';

/** Historique local des analyses, synchronise entre les ecrans. */
export function useHistory() {
  const [entries, setEntries] = useState<HistoryEntry[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let active = true;
    loadHistory().then((loaded) => {
      if (!active) return;
      setEntries(loaded);
      setLoading(false);
    });
    const unsubscribe = subscribeHistory((updated) => {
      if (active) setEntries(updated);
    });
    return () => {
      active = false;
      unsubscribe();
    };
  }, []);

  return { entries, loading, remove: removeHistoryEntry, clear: clearHistory };
}
