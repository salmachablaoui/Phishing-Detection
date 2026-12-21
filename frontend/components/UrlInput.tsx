import { Ionicons } from '@expo/vector-icons';
import * as Clipboard from 'expo-clipboard';
import { useRef, type ComponentRef } from 'react';
import { Pressable, StyleSheet, Text, TextInput, View } from 'react-native';

import { colors, layout, radii } from '@/constants/theme';

type Props = {
  value: string;
  onChangeText: (text: string) => void;
  onSubmit: () => void;
  error?: string | null;
  editable?: boolean;
};

export function UrlInput({ value, onChangeText, onSubmit, error, editable = true }: Props) {
  const inputRef = useRef<ComponentRef<typeof TextInput>>(null);

  const paste = async () => {
    try {
      const text = await Clipboard.getStringAsync();
      if (text) onChangeText(text.trim());
    } catch {
      // Le presse-papiers peut etre indisponible ou refuse (navigateur) : on ignore.
    }
    inputRef.current?.focus();
  };

  return (
    <View style={styles.wrap}>
      <Text style={styles.label} nativeID="url-label">
        URL to analyze
      </Text>
      <View style={[styles.field, !!error && styles.fieldError]}>
        <Ionicons name="link-outline" size={20} color={colors.textFaint} />
        <TextInput
          ref={inputRef}
          value={value}
          onChangeText={onChangeText}
          onSubmitEditing={onSubmit}
          editable={editable}
          placeholder="example.com or https://example.com/login"
          placeholderTextColor={colors.textFaint}
          autoCapitalize="none"
          autoCorrect={false}
          spellCheck={false}
          keyboardType="url"
          returnKeyType="go"
          accessibilityLabel="URL to analyze"
          accessibilityLabelledBy="url-label"
          style={styles.input}
        />
        {value.length > 0 && editable ? (
          <Pressable
            onPress={() => onChangeText('')}
            accessibilityRole="button"
            accessibilityLabel="Clear the URL"
            hitSlop={10}>
            <Ionicons name="close-circle" size={20} color={colors.textFaint} />
          </Pressable>
        ) : null}
        <Pressable
          onPress={paste}
          disabled={!editable}
          accessibilityRole="button"
          accessibilityLabel="Paste from clipboard"
          style={styles.pasteButton}>
          <Ionicons name="clipboard-outline" size={18} color={colors.primaryLight} />
          <Text style={styles.pasteText}>Paste</Text>
        </Pressable>
      </View>
      {error ? (
        <View style={styles.errorRow} accessibilityLiveRegion="polite">
          <Ionicons name="alert-circle" size={16} color={colors.danger} />
          <Text style={styles.errorText}>{error}</Text>
        </View>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  wrap: { gap: 8 },
  label: { color: colors.text, fontSize: 15, fontWeight: '700' },
  field: {
    minHeight: layout.minTouch + 4,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
    paddingLeft: 14,
    paddingRight: 8,
    borderRadius: radii.md,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.bg,
  },
  fieldError: { borderColor: colors.danger },
  input: {
    flex: 1,
    minHeight: layout.minTouch,
    color: colors.text,
    fontSize: 16,
    outlineStyle: 'none',
  } as object,
  pasteButton: {
    minHeight: 36,
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    paddingHorizontal: 12,
    borderRadius: radii.sm,
    backgroundColor: colors.surfaceAlt,
  },
  pasteText: { color: colors.primaryLight, fontSize: 14, fontWeight: '700' },
  errorRow: { flexDirection: 'row', alignItems: 'center', gap: 6 },
  errorText: { flex: 1, color: '#FF8A8A', fontSize: 14 },
});
