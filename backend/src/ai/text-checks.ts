import { type Language, LANGUAGE_NAMES } from '../common/astro-names.js';

/** Letters each language's text must contain (English: Latin only). */
const SCRIPT: Record<Language, RegExp> = {
  az: /[əƏ]/,
  tr: /[ğıİşŞçÇöÖüÜ]/,
  ru: /[а-яА-ЯёЁ]/,
  en: /^[\p{Script=Latin}\p{P}\p{S}\p{N}\p{Zs}]+$/u,
};

/**
 * Problems shared by every AI text: each of [parts] (the longer pieces)
 * must be in [language], and the reader is addressed informally.
 */
export function languageProblems(
  parts: string[],
  language: Language,
): string[] {
  const problems: string[] = [];
  const script = SCRIPT[language];
  if (parts.some((part) => !script.test(part.replace(/\n/g, ' ')))) {
    problems.push(`text is not in ${LANGUAGE_NAMES[language]}`);
  }
  const all = parts.join('\n');
  if (
    language === 'ru' &&
    /(^|[^а-яё])(вы|вас|вам|вами|ваш\p{L}*)(?![а-яё])/iu.test(all)
  ) {
    problems.push('addresses the reader formally (вы); use ты');
  }
  if (
    language === 'az' &&
    /(^|[^\p{L}])(siz|sizin|sizə|sizi)(?!\p{L})/iu.test(all)
  ) {
    problems.push('addresses the reader formally (siz); use sən');
  }
  if (/\b(19|20)\d{2}\b/.test(all))
    problems.push('contains a year; do not write dates');
  return problems;
}

/** Informal-address rule for system prompts. */
export const VOICE_RULE =
  'Always the informal second person singular — Azerbaijani "sən" (sənin, sənə; never "siz", "sizin" or "-nız/-niz" endings; imperatives in the "sən" form such as "et", "qulaq as", "tələsmə", "çəkil" — never the plural "-in/-ın/-un/-ün" forms like "çəkin"), Russian "ты" (твой, тебе; imperatives like "сделай", never "вы", "ваш", "вам", "сделайте"), Turkish "sen" (senin; imperatives like "yap", never "siz" or "yapın"), English "you".';

export const nonEmpty = (v: unknown, max: number): v is string =>
  typeof v === 'string' && v.trim().length > 0 && v.length <= max;
