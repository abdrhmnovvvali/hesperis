import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import type { Language, Texts } from '../common/astro-names.js';

/**
 * Card meanings, the same files the app ships (content/tarot/{az,en}.json,
 * copied from mobile/assets/content/tarot; a test keeps them in sync).
 * Russian and Turkish readings use the English meanings as source.
 */

export const SPREADS = {
  ppf: ['past', 'present', 'future'],
  mbs: ['mind', 'body', 'spirit'],
  love: ['you', 'partner', 'bond'],
  career: ['situation', 'challenge', 'advice'],
} as const;
export type Spread = keyof typeof SPREADS;

export const POSITION_NAMES: Record<string, Texts> = {
  past: { az: 'Keçmiş', en: 'Past', ru: 'Прошлое', tr: 'Geçmiş' },
  present: { az: 'İndi', en: 'Present', ru: 'Настоящее', tr: 'Şimdi' },
  future: { az: 'Gələcək', en: 'Future', ru: 'Будущее', tr: 'Gelecek' },
  mind: { az: 'Ağıl', en: 'Mind', ru: 'Разум', tr: 'Zihin' },
  body: { az: 'Bədən', en: 'Body', ru: 'Тело', tr: 'Beden' },
  spirit: { az: 'Ruh', en: 'Spirit', ru: 'Дух', tr: 'Ruh' },
  you: { az: 'Sən', en: 'You', ru: 'Ты', tr: 'Sen' },
  partner: { az: 'Partnyor', en: 'Partner', ru: 'Партнёр', tr: 'Partner' },
  bond: { az: 'Əlaqə', en: 'Bond', ru: 'Связь', tr: 'Bağ' },
  situation: { az: 'Vəziyyət', en: 'Situation', ru: 'Ситуация', tr: 'Durum' },
  challenge: { az: 'Çağırış', en: 'Challenge', ru: 'Вызов', tr: 'Zorluk' },
  advice: { az: 'Məsləhət', en: 'Advice', ru: 'Совет', tr: 'Tavsiye' },
};

export interface CardMeaning {
  id: string;
  major: boolean;
  name: string;
  keywords: string[];
  upright: string;
  reversed: string;
  love?: string;
  career?: string;
}

interface RawMajor {
  id: string;
  name: string;
  keywords: string[];
  upright: string;
  reversed: string;
  love?: string;
  career?: string;
}
interface RawContent {
  major: RawMajor[];
  suits: Record<string, { name: string; theme: string }>;
  ranks: {
    rank: number;
    name: string;
    keywords: string[];
    upright: string;
    reversed: string;
  }[];
}

const SUITS = ['cups', 'swords', 'wands', 'pentacles'] as const;

function contentDir(): string {
  const candidates = [
    resolve(process.cwd(), 'content/tarot'),
    resolve(import.meta.dirname, '../../content/tarot'),
    resolve(import.meta.dirname, '../../../content/tarot'),
  ];
  const dir = candidates.find((d) => existsSync(resolve(d, 'en.json')));
  if (!dir) throw new Error('Tarot content not found (content/tarot)');
  return dir;
}

const sentence = (t: string) => (t ? t[0].toUpperCase() + t.slice(1) : t);

/** Mirrors the app's TarotContentDataSource, card ids and names included. */
function build(
  raw: RawContent,
  language: 'az' | 'en',
): Map<string, CardMeaning> {
  const cards = new Map<string, CardMeaning>();
  for (const m of raw.major) cards.set(m.id, { ...m, major: true });
  for (const suit of SUITS) {
    const s = raw.suits[suit];
    for (const r of raw.ranks) {
      const id = `${suit}_${String(r.rank).padStart(2, '0')}`;
      cards.set(id, {
        id,
        major: false,
        name: language === 'az' ? `${s.name} ${r.name}` : `${r.name} ${s.name}`,
        keywords: r.keywords,
        upright: sentence(r.upright.replaceAll('{theme}', s.theme)),
        reversed: sentence(r.reversed.replaceAll('{theme}', s.theme)),
      });
    }
  }
  return cards;
}

let decks: Record<'az' | 'en', Map<string, CardMeaning>> | undefined;

function load() {
  if (!decks) {
    const dir = contentDir();
    const read = (l: 'az' | 'en') =>
      JSON.parse(readFileSync(resolve(dir, `${l}.json`), 'utf8')) as RawContent;
    decks = { az: build(read('az'), 'az'), en: build(read('en'), 'en') };
  }
  return decks;
}

/** The deck used as source for [language] (Azerbaijani or English). */
export function deck(language: Language): Map<string, CardMeaning> {
  return load()[language === 'az' ? 'az' : 'en'];
}

export const isCardId = (id: string): boolean => load().en.has(id);
