// Used by scripts/import-places.mjs. src/places/normalize.ts mirrors it
// (normalize.spec.ts keeps the two identical).
// Folds case, diacritics and Azerbaijani/Turkish letters so "Bakı", "BAKI"
// and "baki" all match; Cyrillic stays Cyrillic ("Баку" → "баку").

const FOLD = { ı: 'i', ə: 'e', ß: 'ss', ø: 'o', æ: 'ae', œ: 'oe', đ: 'd', ł: 'l', ʻ: '', ʼ: '', '’': '', "'": '', '`': '' };

/** @param {string} value */
export function normalizePlace(value) {
  return value
    .toLowerCase()
    .replace(/[ıəßøæœđłʻʼ’'`]/g, (c) => FOLD[c])
    .normalize('NFD')
    .replace(/\p{M}/gu, '')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}
