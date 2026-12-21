export const MAX_URL_LENGTH = 2048;

// "http://", "https://", "ftp://"... (un protocole suivi de //)
const HAS_SCHEME = /^[a-z][a-z0-9+.-]*:\/\//i;
// "mailto:", "javascript:", "data:"... mais pas "example.com:8080"
const OTHER_SCHEME = /^[a-z][a-z0-9+.-]*:(?!\d+(?:[/?#]|$))/i;

/** Ajoute https:// si aucun protocole n'est saisi (comme le fait le backend). */
export function addDefaultScheme(value: string): string {
  return HAS_SCHEME.test(value) ? value : `https://${value}`;
}

/**
 * Validation cote client (memes regles que le backend, qui reste l'autorite).
 * Accepte "example.com" comme "https://example.com/page".
 * Retourne un message d'erreur, ou null si l'entree est acceptable.
 */
export function validateUrl(raw: string): string | null {
  const value = raw.trim();
  if (!value) return 'Please enter a URL or a domain name.';
  if (value.length > MAX_URL_LENGTH) return `The URL is too long (maximum ${MAX_URL_LENGTH} characters).`;
  if (/\s/.test(value)) return 'The URL must not contain spaces.';

  const hasScheme = HAS_SCHEME.test(value);
  if (!hasScheme && OTHER_SCHEME.test(value)) {
    return 'Unsupported link type. Enter a web address such as example.com or https://example.com.';
  }
  if (hasScheme && !/^https?:\/\//i.test(value)) return 'Only http:// and https:// links are supported.';

  const authority = addDefaultScheme(value).replace(/^https?:\/\//i, '').split(/[/?#]/)[0];
  const host = authority.replace(/^.*@/, '').replace(/:\d*$/, '');
  if (!host) return 'The URL must contain a domain name.';
  if (!hasScheme && !(host.includes('.') || host.toLowerCase() === 'localhost' || host.includes(':'))) {
    return 'Enter a valid domain name (for example example.com).';
  }
  return null;
}
