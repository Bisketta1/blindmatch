/** Hint only (the client never blocks): a first blind date should be somewhere public, not at someone's home. */
const PRIVATE_WORDS = ['hemma', 'lägenhet', 'lagenhet', 'hos mig', 'hos dig', 'min bostad', 'din bostad', 'villa', 'mitt hus', 'ditt hus', 'studentrum'];

export function looksPrivate(place: string, address: string): boolean {
  const text = `${place} ${address}`.toLowerCase();
  if (PRIVATE_WORDS.some((w) => text.includes(w))) return true;
  // "Storgatan 12 lgh 1102" style: an apartment number in the address.
  return /\blgh\b|\blägenhet\s*\d|\bvåning\s*\d/.test(text);
}
