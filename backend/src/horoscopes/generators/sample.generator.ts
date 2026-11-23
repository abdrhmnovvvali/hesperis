import { Injectable } from '@nestjs/common';
import { seededRandom, stableHash } from '../../common/stable-hash.js';
import {
  CATEGORIES,
  type Category,
  type GenerateInput,
  type HoroscopeGenerator,
  type HoroscopePayload,
  type Period,
} from '../horoscope.types.js';

interface Pool {
  summaries: Record<Period, string[]>;
  headlines: Record<Category, string[]>;
  bodies: Record<Category, string[]>;
  dos: string[];
  donts: string[];
  colors: Array<[string, string]>;
  transits: Array<[string, string]>;
}

/**
 * Deterministic placeholder content (same sign + period + start + language →
 * same text). Lets the API and app work end-to-end before the AI generator.
 */
@Injectable()
export class SampleHoroscopeGenerator implements HoroscopeGenerator {
  readonly name = 'sample';

  async generate(input: GenerateInput): Promise<HoroscopePayload> {
    const p = POOLS[input.language] ?? POOLS.en;
    const rnd = seededRandom(
      stableHash([input.sign, input.period, input.periodStart, input.language]),
    );
    const pick = <T>(list: T[]): T => list[Math.floor(rnd() * list.length)];
    const rating = () => 2 + Math.floor(rnd() * 4);
    const shuffled = <T>(list: T[]) => [...list].sort(() => rnd() - 0.5);
    const [colorName, color] = pick(p.colors);
    const [transitTitle, transitBody] = pick(p.transits);

    return {
      summary: pick(p.summaries[input.period]),
      ratings: {
        love: rating(),
        career: rating(),
        health: rating(),
        energy: rating(),
      },
      lucky: {
        colorName,
        color,
        number: 1 + Math.floor(rnd() * 9),
        time: pick([
          '07:00–09:00',
          '11:00–13:00',
          '15:00–17:00',
          '19:00–21:00',
        ]),
      },
      sections: Object.fromEntries(
        CATEGORIES.map((c) => [
          c,
          {
            score: 55 + Math.floor(rnd() * 40),
            headline: pick(p.headlines[c]),
            body: pick(p.bodies[c]),
          },
        ]),
      ) as HoroscopePayload['sections'],
      dos: shuffled(p.dos).slice(0, 3),
      donts: shuffled(p.donts).slice(0, 3),
      transit: { title: transitTitle, body: transitBody },
    };
  }
}

const POOLS: Record<string, Pool> = {
  az: {
    summaries: {
      day: [
        'Bu gün sözlərin həmişəkindən güclüdür. Uzun müddət dilə gətirmədiyin hissi paylaşmaq üçün uyğun vaxtdır — əvvəlcə dinlə.',
        'Enerjin yüksəkdir, amma tələsmə. Kiçik, ardıcıl addımlar bu gün ən böyük nəticəni verəcək.',
        'Gözlənilməz bir söhbət yeni qapı aça bilər. Maraqlı ol və suallar ver.',
        'İntuisiyan güclüdür — ilk hissinə güvən, sonra məntiqlə yoxla.',
      ],
      week: [
        'Həftənin ilk yarısı işdə yeni məsuliyyətlər gətirir. Ay dolduqca emosiyalar güclənir; özünə sakit bir axşam ayır.',
        'Bu həftə münasibətlərdə aydınlıq vaxtıdır. Açıq danış, amma mühakimə etmə.',
      ],
      month: [
        'Bu ay şəxsi güc yüksəkdir. Ayın ortasında başlanan layihələr növbəti ay bəhrə verəcək.',
        'Ay boyu münasibətlər ön plandadır — köhnə bağları yenidən canlandır.',
      ],
    },
    headlines: {
      general: ['Sözlərin güc qazanır', 'Səbirlə irəli'],
      love: ['Yaxınlıq üçün açıq qapı', 'Dinləmək danışmaqdan güclüdür'],
      career: ['Detallara diqqət', 'Təşəbbüs göstər'],
      money: ['Səbirli qənaət', 'Kiçik sürpriz gəlir'],
      health: ['Bədənini dinlə', 'Ritm tap'],
    },
    bodies: {
      general: [
        'Söhbətlərdə səmimi ol, amma qərar verməyə tələsmə.',
        'Diqqətini bir işə yönəlt — fokus güc verir.',
      ],
      love: [
        'Dinləmək səni daha çox yaxınlaşdıracaq.',
        'Tanış mühitdə maraqlı bir görüş mümkündür.',
      ],
      career: [
        'Yazışmaları iki dəfə yoxla.',
        'Fikirlərini səsləndirmək üçün uyğun gündür.',
      ],
      money: [
        'Böyük xərcləri həftə sonuna saxla.',
        'Kiçik gəlir sürprizi mümkündür.',
      ],
      health: ['Axşam isti duş sakitləşdirəcək.', 'Qısa gəzintilər və bol su.'],
    },
    dos: [
      'Səmimi danış',
      'Yaradıcı iş',
      'Erkən yat',
      'Gəzintiyə çıx',
      'Jurnal yaz',
      'Nəfəs al',
    ],
    donts: [
      'Ani qərarlar',
      'Böyük xərclər',
      'Köhnə mübahisə',
      'Gec yatmaq',
      'Tələskənlik',
    ],
    colors: [
      ['Bənövşəyi', '#6B53B8'],
      ['Qızılı', '#E6C98A'],
      ['Lavanda', '#C9B8F0'],
      ['Gümüşü', '#C8C8D8'],
    ],
    transits: [
      ['Venera Oğlaqda', 'Ünsiyyətdə yumşaqlıq və ciddilik bir yerdə'],
      ['Mars Şirdə', 'Cəsarət və təşəbbüs artır'],
    ],
  },
  en: {
    summaries: {
      day: [
        'Your words carry extra weight today. It is a good time to share a feeling you have kept to yourself — listen first.',
        'Your energy is high, but do not rush. Small, steady steps bring the biggest results today.',
        'An unexpected conversation may open a new door. Stay curious and ask questions.',
        'Your intuition is strong — trust your first feeling, then check it with logic.',
      ],
      week: [
        'The first half of the week brings new responsibilities. As the Moon grows, so do emotions; save a quiet evening for yourself.',
        'This week is about clarity in relationships. Speak openly, without judgement.',
      ],
      month: [
        'Personal power is high this month. Projects started mid-month bear fruit next month.',
        'Relationships take centre stage — revive old connections.',
      ],
    },
    headlines: {
      general: ['Your words gain power', 'Forward, patiently'],
      love: ['An open door to closeness', 'Listening beats talking'],
      career: ['Mind the details', 'Take the initiative'],
      money: ['Patient saving', 'A small surprise'],
      health: ['Listen to your body', 'Find your rhythm'],
    },
    bodies: {
      general: [
        'Be sincere in conversations, but do not rush decisions.',
        'Focus on one thing — focus gives strength.',
      ],
      love: [
        'Listening will bring you closer.',
        'An interesting meeting in a familiar place is possible.',
      ],
      career: [
        'Double-check your messages.',
        'A good day to voice your ideas.',
      ],
      money: [
        'Save big purchases for the weekend.',
        'A small income surprise is possible.',
      ],
      health: [
        'A warm evening shower will calm you.',
        'Short walks and plenty of water.',
      ],
    },
    dos: [
      'Speak sincerely',
      'Creative work',
      'Sleep early',
      'Take a walk',
      'Journal',
      'Breathe',
    ],
    donts: [
      'Snap decisions',
      'Big purchases',
      'Old arguments',
      'Late nights',
      'Rushing',
    ],
    colors: [
      ['Violet', '#6B53B8'],
      ['Gold', '#E6C98A'],
      ['Lavender', '#C9B8F0'],
      ['Silver', '#C8C8D8'],
    ],
    transits: [
      [
        'Venus in Capricorn',
        'Softness and seriousness together in communication',
      ],
      ['Mars in Leo', 'Courage and initiative rise'],
    ],
  },
};
