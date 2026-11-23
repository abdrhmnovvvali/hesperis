import { Injectable, Logger } from '@nestjs/common';
import type { Planet } from '../../astro/astro.math.js';
import {
  asLanguage,
  type Language,
  EVENT_NAMES,
  LANGUAGE_NAMES,
  PHASE_NAMES,
  PLANET_NAMES,
  SIGN_NAMES,
} from '../../common/astro-names.js';
import { GeminiClient } from '../../ai/gemini.client.js';
import {
  languageProblems,
  nonEmpty,
  VOICE_RULE,
} from '../../ai/text-checks.js';
import {
  areaScores,
  horoscopeFacts,
  type HoroscopeFacts,
  stars,
} from '../facts.js';
import {
  CATEGORIES,
  type GenerateInput,
  type HoroscopeGenerator,
  type HoroscopePayload,
} from '../horoscope.types.js';
import { falseClaims } from '../claims.js';
import { SampleHoroscopeGenerator } from './sample.generator.js';

/** The part of the reading the model writes; numbers come from the facts. */
export interface AiText {
  summary: string;
  sections: Record<
    (typeof CATEGORIES)[number],
    { headline: string; body: string }
  >;
  dos: string[];
  donts: string[];
  transit: { title: string; body: string };
}

const SECTION = {
  type: 'OBJECT',
  properties: { headline: { type: 'STRING' }, body: { type: 'STRING' } },
  required: ['headline', 'body'],
};

const TRANSIT = {
  type: 'OBJECT',
  properties: { title: { type: 'STRING' }, body: { type: 'STRING' } },
  required: ['title', 'body'],
};

const RESPONSE_SCHEMA = {
  type: 'OBJECT',
  properties: {
    summary: { type: 'STRING' },
    sections: {
      type: 'OBJECT',
      properties: Object.fromEntries(CATEGORIES.map((c) => [c, SECTION])),
      required: [...CATEGORIES],
    },
    dos: { type: 'ARRAY', items: { type: 'STRING' } },
    donts: { type: 'ARRAY', items: { type: 'STRING' } },
    transit: TRANSIT,
  },
  required: ['summary', 'sections', 'dos', 'donts', 'transit'],
};

const PERIOD_WORDS: Record<GenerateInput['period'], string> = {
  day: 'today',
  week: 'this week',
  month: 'this month',
};

/**
 * Horoscopes written by Gemini, grounded in the day's real sky. The model
 * gets the ephemeris facts for the sign and period, may only talk about
 * those, and its answer is checked: wrong language, missing parts or a
 * planet that isn't in the facts → one retry, then an error (the service
 * falls back to the sample text and doesn't cache it).
 */
@Injectable()
export class GeminiHoroscopeGenerator implements HoroscopeGenerator {
  private readonly logger = new Logger(GeminiHoroscopeGenerator.name);
  private readonly numbers = new SampleHoroscopeGenerator();

  readonly name = 'ai:gemini';

  constructor(private readonly gemini: GeminiClient) {}

  async generate(input: GenerateInput): Promise<HoroscopePayload> {
    const facts = horoscopeFacts(input.sign, input.period, input.periodStart);
    const language = asLanguage(input.language);

    let feedback: string | undefined;
    for (let attempt = 1; attempt <= 2; attempt++) {
      const base = prompt(facts, language);
      const text = await this.gemini.json({
        system: SYSTEM,
        prompt: feedback ? `${base}\n\n${feedback}` : base,
        schema: RESPONSE_SCHEMA,
      });
      const problems = validate(text, language, facts);
      if (!problems.length) return this.assemble(input, facts, text as AiText);
      this.logger.warn(
        `${input.sign}/${input.period}/${language} attempt ${attempt}: ${problems.join('; ')}`,
      );
      feedback = `Your previous answer was rejected: ${problems.join('; ')}. Fix these and answer again.`;
    }
    throw new Error(
      `AI horoscope rejected for ${input.sign}/${input.period}/${language}`,
    );
  }

  private async assemble(
    input: GenerateInput,
    facts: HoroscopeFacts,
    text: AiText,
  ): Promise<HoroscopePayload> {
    const scores = areaScores(facts);
    // Lucky colour / number / time stay the deterministic sample values.
    const { lucky } = await this.numbers.generate(input);
    const general = Math.round(
      (scores.love + scores.career + scores.money + scores.health) / 4,
    );
    const sectionScore = {
      general,
      love: scores.love,
      career: scores.career,
      money: scores.money,
      health: scores.health,
    };
    return {
      summary: text.summary.trim(),
      ratings: {
        love: stars(scores.love),
        career: stars(scores.career),
        health: stars(scores.health),
        energy: stars(scores.energy),
      },
      lucky,
      sections: Object.fromEntries(
        CATEGORIES.map((c) => [
          c,
          {
            score: sectionScore[c],
            headline: text.sections[c].headline.trim(),
            body: text.sections[c].body.trim(),
          },
        ]),
      ) as HoroscopePayload['sections'],
      dos: text.dos
        .map((s) => s.trim())
        .filter(Boolean)
        .slice(0, 3),
      donts: text.donts
        .map((s) => s.trim())
        .filter(Boolean)
        .slice(0, 3),
      transit: {
        title: text.transit.title.trim(),
        body: text.transit.body.trim(),
      },
    };
  }
}

const SYSTEM = `You write horoscopes for Hesperis, a calm, premium astrology app.

Ground rules — these matter more than style:
- Base every astrological statement ONLY on the FACTS given. Never add a planet, sign, aspect, retrograde, eclipse, date or event that is not in the facts.
- Put each planet only in the sign the facts give it, and call a planet retrograde only if the facts say so.
- Do not write calendar dates, clock times or numbers. Do not promise concrete events (meeting someone, money arriving, illness). No medical, legal or financial advice.
- Houses are counted from the reader's sign (whole-sign solar houses): 1 self, 2 money and values, 3 communication, 4 home and family, 5 love, joy and creativity, 6 work routine and health habits, 7 partners, 8 shared resources and intimacy, 9 learning and travel, 10 career and reputation, 11 friends and hopes, 12 rest and the inner world. Use these meanings when you explain what a placement touches.
- Use the native names for Moon phases and events exactly as given in the facts.
- Retrograde planets ask to review and slow down; full moons bring culmination and release; new moons favour intentions and beginnings.

Voice: warm, grounded, specific. ${VOICE_RULE} Reflective, never fatalistic or fear-based. Natural, idiomatic, grammatically correct text in the requested language only, using the given native names for signs and planets.`;

function prompt(facts: HoroscopeFacts, language: Language): string {
  const sign = (s: keyof typeof SIGN_NAMES) => SIGN_NAMES[s][language];
  const planet = (p: Planet) => PLANET_NAMES[p][language];
  const lines: string[] = [];
  lines.push(`Language: ${LANGUAGE_NAMES[language]}.`);
  lines.push(
    `Reader's sign: ${sign(facts.sign)}. Period: ${PERIOD_WORDS[facts.period]} (${facts.from} to ${facts.to}).`,
  );
  lines.push('');
  lines.push('FACTS');
  lines.push(
    `Moon: ${PHASE_NAMES[facts.moon.phase][language]} (${Math.round(facts.moon.illumination * 100)}% lit) in ${sign(facts.moon.sign)}, house ${houseOfMoon(facts)} from the reader.`,
  );
  lines.push('Planets (sign, house from the reader, motion):');
  for (const p of facts.planets) {
    if (p.planet === 'moon') continue;
    lines.push(
      `- ${planet(p.planet)}: ${sign(p.sign)}, house ${p.house}${p.retrograde ? ', retrograde' : ''}`,
    );
  }
  if (facts.aspects.length) {
    lines.push('Aspects between planets:');
    for (const a of facts.aspects)
      lines.push(`- ${planet(a.a)} ${a.type} ${planet(a.b)}`);
  }
  if (facts.events.length) {
    lines.push('Events in this period:');
    for (const e of facts.events) {
      const who = e.planet ? `${planet(e.planet)} ` : '';
      lines.push(
        `- ${who}${EVENT_NAMES[e.type]?.[language] ?? e.type}${e.retrograde ? ' (retrograde)' : ''}: ${sign(e.sign)}, house ${e.house}`,
      );
    }
  } else {
    lines.push('Events in this period: none.');
  }
  lines.push('');
  lines.push(`Main focus for the "transit" part: ${focus(facts, language)}.`);
  lines.push('');
  lines.push('WRITE (JSON):');
  lines.push(
    facts.period === 'day'
      ? '- summary: 2–3 sentences on the overall tone of the day, naming the main sky influence.'
      : '- summary: 3–4 sentences on the main themes of the period and how they unfold.',
  );
  lines.push(
    '- sections.general, love, career, money, health: headline (max 6 words) and body (2 sentences), each tied to the relevant houses or planets from the facts.',
  );
  lines.push('- dos and donts: exactly 3 short actions each (max 6 words).');
  lines.push(
    '- transit: title (max 6 words) naming the main focus, body (2 sentences) explaining what it means for the reader.',
  );
  return lines.join('\n');
}

const houseOfMoon = (f: HoroscopeFacts): number =>
  f.planets.find((p) => p.planet === 'moon')?.house ?? 1;

/** The most notable fact: an eclipse, a lunation, a station, an ingress, else the Moon. */
function focus(facts: HoroscopeFacts, language: Language): string {
  const rank = (t: string) =>
    ({
      solarEclipse: 0,
      lunarEclipse: 0,
      newMoon: 1,
      fullMoon: 1,
      stationRetrograde: 2,
      stationDirect: 2,
      ingress: 3,
    })[t] ?? 9;
  const slowFirst = facts.events
    .filter((e) => !(e.type === 'ingress' && e.planet === 'moon'))
    .sort((a, b) => rank(a.type) - rank(b.type));
  const e = slowFirst[0];
  if (e) {
    const who = e.planet ? `${PLANET_NAMES[e.planet][language]} ` : '';
    return `${who}${EVENT_NAMES[e.type]?.[language] ?? e.type}: ${SIGN_NAMES[e.sign][language]} (house ${e.house})`;
  }
  const retro = facts.planets.find((p) => p.retrograde && p.planet !== 'moon');
  if (retro)
    return `${PLANET_NAMES[retro.planet][language]} retrograde in ${SIGN_NAMES[retro.sign][language]} (house ${retro.house})`;
  return `the Moon in ${SIGN_NAMES[facts.moon.sign][language]} (house ${houseOfMoon(facts)})`;
}

/** Problems with the model's answer; empty when it can be used. */
export function validate(
  value: unknown,
  language: Language,
  facts: HoroscopeFacts,
): string[] {
  const problems: string[] = [];
  if (!value || typeof value !== 'object')
    return ['answer is not the requested JSON object'];
  const t = value as Partial<AiText>;
  if (!nonEmpty(t.summary, 700)) problems.push('summary missing or too long');
  for (const c of CATEGORIES) {
    const s = t.sections?.[c];
    if (!s || !nonEmpty(s.headline, 80) || !nonEmpty(s.body, 400))
      problems.push(`section ${c} missing or too long`);
  }
  for (const key of ['dos', 'donts'] as const) {
    const list = t[key];
    if (
      !Array.isArray(list) ||
      list.length < 2 ||
      !list.every((x) => nonEmpty(x, 80))
    )
      problems.push(`${key} must be 3 short items`);
  }
  if (
    !t.transit ||
    !nonEmpty(t.transit.title, 80) ||
    !nonEmpty(t.transit.body, 400)
  )
    problems.push('transit missing or too long');
  if (problems.length) return problems;

  const all = [
    t.summary!,
    ...CATEGORIES.flatMap((c) => [
      t.sections![c].headline,
      t.sections![c].body,
    ]),
    ...t.dos!,
    ...t.donts!,
    t.transit!.title,
    t.transit!.body,
  ].join('\n');

  // Every longer part must be in the language, not just the text overall.
  problems.push(
    ...languageProblems(
      [
        t.summary!,
        t.transit!.body,
        ...CATEGORIES.map(
          (c) => `${t.sections![c].headline} ${t.sections![c].body}`,
        ),
      ],
      language,
    ),
  );
  problems.push(...falseClaims(all, facts, language));
  return problems;
}
