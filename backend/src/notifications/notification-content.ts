import type { Planet, Sign } from '../astro/astro.math.js';
import {
  asLanguage,
  PLANET_NAMES,
  SIGN_NAMES,
  type Texts,
} from '../common/astro-names.js';

export { LANGUAGES, type Language } from '../common/astro-names.js';

export type NotificationType = 'morning' | 'evening' | 'moon' | 'retrograde';

export interface NotificationContent {
  type: NotificationType;
  title: string;
  body: string;
  /** App route opened when the notification is tapped. */
  route: string;
}

const lang = asLanguage;

/** Planets whose stations are worth a push. */
export const STATION_PLANETS = new Set<Planet>(['mercury', 'venus', 'mars']);

const MORNING_TITLE: Texts = {
  az: 'Səhər mesajın hazırdır',
  en: 'Your morning message is ready',
  ru: 'Твоё утреннее послание готово',
  tr: 'Sabah mesajın hazır',
};

const EVENING_TITLE: Texts = {
  az: 'Günü bağla',
  en: 'Close your day',
  ru: 'Заверши день',
  tr: 'Günü kapat',
};

const EVENING_PROMPTS: Texts[] = [
  {
    az: 'Bu gün minnətdar olduğun 3 şey nədir?',
    en: 'What are 3 things you are grateful for today?',
    ru: 'За какие 3 вещи ты благодарен(а) сегодня?',
    tr: 'Bugün minnettar olduğun 3 şey ne?',
  },
  {
    az: 'Bu gün özün haqqında nə öyrəndin?',
    en: 'What did you learn about yourself today?',
    ru: 'Что ты сегодня узнал(а) о себе?',
    tr: 'Bugün kendin hakkında ne öğrendin?',
  },
  {
    az: 'Bu günün ən yumşaq anı hansı idi?',
    en: 'What was the gentlest moment of your day?',
    ru: 'Какой момент дня был самым тёплым?',
    tr: 'Bugünün en yumuşak anı hangisiydi?',
  },
  {
    az: 'Sabaha hansı niyyətlə girmək istəyirsən?',
    en: 'What intention do you want to carry into tomorrow?',
    ru: 'С каким намерением ты хочешь войти в завтра?',
    tr: 'Yarına hangi niyetle girmek istiyorsun?',
  },
  {
    az: 'Bu gün nəyi buraxmağa hazırsan?',
    en: 'What are you ready to let go of tonight?',
    ru: 'Что ты готов(а) отпустить сегодня?',
    tr: 'Bu gece neyi bırakmaya hazırsın?',
  },
];

const NEW_MOON: { title: Texts; body: Texts } = {
  title: {
    az: 'Bu gün Yeni Ay · {sign}',
    en: 'New Moon today · {sign}',
    ru: 'Сегодня новолуние · {sign}',
    tr: 'Bugün Yeni Ay · {sign}',
  },
  body: {
    az: 'Yeni başlanğıclar üçün niyyətini yaz.',
    en: 'Write down your intention for a fresh start.',
    ru: 'Запиши своё намерение для нового начала.',
    tr: 'Yeni başlangıçlar için niyetini yaz.',
  },
};

const FULL_MOON: { title: Texts; body: Texts } = {
  title: {
    az: 'Bu gün Tam Ay · {sign}',
    en: 'Full Moon today · {sign}',
    ru: 'Сегодня полнолуние · {sign}',
    tr: 'Bugün Dolunay · {sign}',
  },
  body: {
    az: 'Buraxmağa hazır olduğun nə var?',
    en: 'What are you ready to release?',
    ru: 'Что ты готов(а) отпустить?',
    tr: 'Bırakmaya hazır olduğun ne var?',
  },
};

const SOLAR_ECLIPSE: Texts = {
  az: 'Bu gün Günəş tutulması · {sign}',
  en: 'Solar eclipse today · {sign}',
  ru: 'Сегодня солнечное затмение · {sign}',
  tr: 'Bugün Güneş tutulması · {sign}',
};

const LUNAR_ECLIPSE: Texts = {
  az: 'Bu gün Ay tutulması · {sign}',
  en: 'Lunar eclipse today · {sign}',
  ru: 'Сегодня лунное затмение · {sign}',
  tr: 'Bugün Ay tutulması · {sign}',
};

const STATION_RETRO: { title: Texts; body: Texts } = {
  title: {
    az: '{planet} bu gün retroqrad olur',
    en: '{planet} turns retrograde today',
    ru: '{planet} сегодня становится ретроградным',
    tr: '{planet} bugün retro hareketine başlıyor',
  },
  body: {
    az: 'Tələsmə: yoxla, yenidən düşün, yarımçıq işləri tamamla.',
    en: 'Slow down: review, rethink and finish what is open.',
    ru: 'Не спеши: перепроверь, переосмысли, заверши начатое.',
    tr: 'Acele etme: gözden geçir, yeniden düşün, yarım kalanları bitir.',
  },
};

const STATION_DIRECT: { title: Texts; body: Texts } = {
  title: {
    az: '{planet} düz hərəkətə keçir',
    en: '{planet} turns direct',
    ru: '{planet} переходит в директное движение',
    tr: '{planet} düz harekete geçiyor',
  },
  body: {
    az: 'Dayanan işlər yenidən hərəkətə gəlir.',
    en: 'What was stuck starts moving again.',
    ru: 'Застоявшиеся дела снова приходят в движение.',
    tr: 'Duran işler yeniden harekete geçiyor.',
  },
};

const fill = (text: string, values: Record<string, string>): string =>
  text.replace(/\{(\w+)\}/g, (_, key: string) => values[key] ?? '');

/** First sentence of a horoscope, short enough for a lock-screen preview. */
export function teaser(text: string, max = 160): string {
  const first = text.trim().split(/(?<=[.!?…])\s/)[0] ?? '';
  return first.length <= max ? first : `${first.slice(0, max - 1).trimEnd()}…`;
}

const MORNING_INVITE: Texts = {
  az: 'Bu gün göy sənə nə deyir? Günün mesajına bax.',
  en: 'What does the sky say to you today? Open your daily message.',
  ru: 'Что небо говорит тебе сегодня? Открой послание дня.',
  tr: 'Gökyüzü bugün sana ne söylüyor? Günün mesajına bak.',
};

/** [horoscopeSummary] null → a neutral invitation (no sky claims). */
export function morningContent(
  language: string,
  name: string | null,
  horoscopeSummary: string | null,
): NotificationContent {
  const l = lang(language);
  const line = horoscopeSummary ? teaser(horoscopeSummary) : MORNING_INVITE[l];
  return {
    type: 'morning',
    title: MORNING_TITLE[l],
    body: name
      ? `${name}, ${line.charAt(0).toLocaleLowerCase(l)}${line.slice(1)}`
      : line,
    route: '/cosmos/horoscope',
  };
}

/** [day] picks the prompt, so it changes every day. */
export function eveningContent(
  language: string,
  day: number,
): NotificationContent {
  const l = lang(language);
  return {
    type: 'evening',
    title: EVENING_TITLE[l],
    body: EVENING_PROMPTS[day % EVENING_PROMPTS.length][l],
    route: '/today/evening',
  };
}

export function moonContent(
  language: string,
  type: 'newMoon' | 'fullMoon' | 'solarEclipse' | 'lunarEclipse',
  sign: Sign,
): NotificationContent {
  const l = lang(language);
  const values = { sign: SIGN_NAMES[sign][l] };
  const full = type === 'fullMoon' || type === 'lunarEclipse';
  const title =
    type === 'solarEclipse'
      ? SOLAR_ECLIPSE
      : type === 'lunarEclipse'
        ? LUNAR_ECLIPSE
        : full
          ? FULL_MOON.title
          : NEW_MOON.title;
  return {
    type: 'moon',
    title: fill(title[l], values),
    body: (full ? FULL_MOON : NEW_MOON).body[l],
    route: full ? '/ritual/full-moon' : '/ritual/moon-calendar',
  };
}

export function stationContent(
  language: string,
  type: 'stationRetrograde' | 'stationDirect',
  planet: Planet,
): NotificationContent {
  const l = lang(language);
  const texts = type === 'stationRetrograde' ? STATION_RETRO : STATION_DIRECT;
  const values = { planet: PLANET_NAMES[planet][l] };
  return {
    type: 'retrograde',
    title: fill(texts.title[l], values),
    body: texts.body[l],
    route: '/cosmos',
  };
}
