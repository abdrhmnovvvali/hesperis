import { Injectable, Logger } from '@nestjs/common';
import { GeminiClient } from '../ai/gemini.client.js';
import { languageProblems, nonEmpty, VOICE_RULE } from '../ai/text-checks.js';
import { type Language, LANGUAGE_NAMES } from '../common/astro-names.js';
import {
  type CardMeaning,
  deck,
  POSITION_NAMES,
  type Spread,
  SPREADS,
} from './tarot.content.js';

export interface DrawnCard {
  id: string;
  reversed: boolean;
}

export interface DeepReading {
  overview: string;
  cards: { position: string; title: string; body: string }[];
  advice: string;
  /** Reflection on the question; null when there was none. */
  answer: string | null;
}

export interface ReadingInput {
  spread: Spread;
  cards: DrawnCard[];
  question: string | null;
  language: Language;
}

const CARD = {
  type: 'OBJECT',
  properties: { title: { type: 'STRING' }, body: { type: 'STRING' } },
  required: ['title', 'body'],
};

const SCHEMA = {
  type: 'OBJECT',
  properties: {
    overview: { type: 'STRING' },
    cards: { type: 'ARRAY', items: CARD },
    advice: { type: 'STRING' },
    answer: { type: 'STRING' },
  },
  required: ['overview', 'cards', 'advice', 'answer'],
};

const SYSTEM = `You are the tarot reader of Hesperis, a calm, premium self-reflection app.

Ground rules — these matter more than style:
- Interpret ONLY the cards given, in their given positions and orientation (upright or reversed), using the meanings provided. Never mention, add or swap in any other tarot card.
- Tarot here is a tool for reflection, not fortune telling: no concrete predictions (meeting someone, money arriving, illness, deadlines), no dates, no numbers, no medical, legal or financial advice. Never fatalistic or fear-based.
- Tie each card to its position's role in the spread and, when there is a question, to that question.
- If there is no question, "answer" is an empty string.

Voice: warm, grounded, specific, insightful. ${VOICE_RULE} Natural, idiomatic, grammatically correct text in the requested language only. Use the card names exactly as given.`;

/**
 * The deep reading of a 3-card spread, written by Gemini from the cards'
 * own meanings and checked (structure, language, address, no other cards).
 */
@Injectable()
export class TarotInterpreter {
  private readonly logger = new Logger(TarotInterpreter.name);

  constructor(private readonly gemini: GeminiClient) {}

  get enabled(): boolean {
    return this.gemini.enabled;
  }

  async interpret(input: ReadingInput): Promise<DeepReading> {
    const cards = deck(input.language);
    const drawn = input.cards.map((c) => ({ ...c, meaning: cards.get(c.id)! }));
    const positions = SPREADS[input.spread].map(
      (p) => POSITION_NAMES[p][input.language],
    );
    const base = prompt(input, drawn, positions);

    let feedback = '';
    for (let attempt = 1; attempt <= 2; attempt++) {
      const answer = await this.gemini.json({
        system: SYSTEM,
        prompt: feedback ? `${base}\n\n${feedback}` : base,
        schema: SCHEMA,
        temperature: 0.7,
      });
      const problems = validateReading(
        answer,
        input,
        drawn.map((d) => d.meaning),
      );
      if (!problems.length)
        return shape(answer as RawReading, positions, !!input.question);
      this.logger.warn(
        `tarot ${input.spread}/${input.language} attempt ${attempt}: ${problems.join('; ')}`,
      );
      feedback = `Your previous answer was rejected: ${problems.join('; ')}. Fix these and answer again.`;
    }
    throw new Error('AI tarot reading rejected');
  }
}

interface RawReading {
  overview: string;
  cards: { title: string; body: string }[];
  advice: string;
  answer?: string;
}

function prompt(
  input: ReadingInput,
  drawn: (DrawnCard & { meaning: CardMeaning })[],
  positions: string[],
): string {
  const lines = [
    `Language: ${LANGUAGE_NAMES[input.language]}.`,
    `Spread: ${positions.join(' · ')}.`,
  ];
  lines.push(
    input.question
      ? `The reader's question: "${input.question}"`
      : 'The reader asked no question.',
  );
  lines.push('', 'CARDS (in order)');
  drawn.forEach((d, i) => {
    const m = d.meaning;
    lines.push(
      `${i + 1}. Position "${positions[i]}": ${m.name}, ${d.reversed ? 'REVERSED' : 'upright'}`,
    );
    lines.push(`   Keywords: ${m.keywords.join(', ')}`);
    lines.push(
      `   Meaning (${d.reversed ? 'reversed' : 'upright'}): ${d.reversed ? m.reversed : m.upright}`,
    );
    if (m.love) lines.push(`   In love: ${m.love}`);
    if (m.career) lines.push(`   In work: ${m.career}`);
  });
  lines.push('', 'WRITE (JSON):');
  lines.push(
    '- overview: 3–4 sentences reading the three cards together as one story along the spread.',
  );
  lines.push(
    '- cards: exactly 3 items in the same order; title (max 6 words, about the card in its position) and body (3–4 sentences: what this card says in this position, upright/reversed nuance, link to the question if any).',
  );
  lines.push(
    '- answer: if there is a question, 2–3 sentences reflecting on it through the cards (no yes/no certainty); else "".',
  );
  lines.push(
    '- advice: one or two sentences with a gentle, practical step for this week.',
  );
  return lines.join('\n');
}

/** Problems with the model's answer; empty when it can be used. */
export function validateReading(
  value: unknown,
  input: ReadingInput,
  drawn: CardMeaning[],
): string[] {
  if (!value || typeof value !== 'object')
    return ['answer is not the requested JSON object'];
  const r = value as Partial<RawReading>;
  const problems: string[] = [];
  if (!nonEmpty(r.overview, 1000))
    problems.push('overview missing or too long');
  if (!Array.isArray(r.cards) || r.cards.length !== 3) {
    problems.push('cards must have exactly 3 items');
  } else if (
    !r.cards.every((c) => nonEmpty(c?.title, 90) && nonEmpty(c?.body, 800))
  ) {
    problems.push('each card needs a short title and a body');
  }
  if (!nonEmpty(r.advice, 450)) problems.push('advice missing or too long');
  if (input.question && !nonEmpty(r.answer, 600))
    problems.push('answer to the question is missing');
  if (problems.length) return problems;

  const parts = [
    r.overview!,
    r.advice!,
    ...r.cards!.map((c) => `${c.title} ${c.body}`),
  ];
  if (input.question) parts.push(r.answer!);
  problems.push(...languageProblems(parts, input.language));

  // Another Major Arcana card named = a card that wasn't drawn. Checked in
  // the languages the deck exists in (names are given verbatim there), for
  // names that can't be ordinary words ("Ulduz", "The World" can).
  if (input.language === 'az' || input.language === 'en') {
    const text = parts.join('\n').toLocaleLowerCase();
    const drawnIds = new Set(drawn.map((d) => d.id));
    for (const id of DISTINCTIVE[input.language]) {
      if (drawnIds.has(id)) continue;
      const name = deck(input.language).get(id)!.name;
      if (
        new RegExp(
          `(^|[^\\p{L}])${escape(name.toLocaleLowerCase())}`,
          'u',
        ).test(text)
      ) {
        problems.push(`mentions ${name}, which was not drawn`);
      }
    }
  }
  return problems;
}

/** Major Arcana whose names never occur as everyday words. */
const DISTINCTIVE: Record<'az' | 'en', string[]> = {
  az: [
    'major_01',
    'major_02',
    'major_03',
    'major_04',
    'major_05',
    'major_09',
    'major_10',
    'major_12',
    'major_14',
    'major_16',
  ],
  en: [
    'major_01',
    'major_02',
    'major_03',
    'major_04',
    'major_05',
    'major_07',
    'major_09',
    'major_10',
    'major_12',
    'major_14',
    'major_15',
    'major_16',
    'major_20',
  ],
};

const escape = (s: string) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

function shape(
  r: RawReading,
  positions: string[],
  hasQuestion: boolean,
): DeepReading {
  return {
    overview: r.overview.trim(),
    cards: r.cards.map((c, i) => ({
      position: positions[i],
      title: c.title.trim(),
      body: c.body.trim(),
    })),
    advice: r.advice.trim(),
    answer: hasQuestion && r.answer?.trim() ? r.answer.trim() : null,
  };
}
