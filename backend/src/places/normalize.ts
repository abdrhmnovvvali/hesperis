// Mirror of scripts/places-normalize.mjs (used by the importer); the spec
// asserts both produce identical keys. Change them together.

const FOLD: Record<string, string> = {
  ı: 'i',
  ə: 'e',
  ß: 'ss',
  ø: 'o',
  æ: 'ae',
  œ: 'oe',
  đ: 'd',
  ł: 'l',
  ʻ: '',
  ʼ: '',
  '’': '',
  "'": '',
  '`': '',
};

/** "Bakı" / "BAKI" / "baki" → "baki"; "Баку" → "баку". */
export function normalizePlace(value: string): string {
  return value
    .toLowerCase()
    .replace(/[ıəßøæœđłʻʼ’'`]/g, (c) => FOLD[c])
    .normalize('NFD')
    .replace(/\p{M}/gu, '')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}
