# Hesperis: App Store listing

Copy these into App Store Connect → your app → the version page (and App Information).
Primary language: **English (U.S.)**. Russian and Turkish are optional extra localizations
(App Store has no Azerbaijani; users in Azerbaijan see the English page).

## App Information

| Field | Value |
|---|---|
| Category (primary) | **Lifestyle** |
| Category (secondary) | Entertainment |
| Age rating | Answer the questionnaire: no violence, no gambling, no mature content → **4+** (if asked about "Unrestricted Web Access": No) |
| Privacy Policy URL | https://easiergoods.store/privacy |
| Support URL | https://easiergoods.store |
| Marketing URL | https://easiergoods.store (optional) |
| Copyright | 2026 Hesperis |

## Screenshots

`docs/store/screenshots/` — six PNGs, **1320 × 2868** (iPhone 6.9" display).
Upload them in this order in the 6.9" slot; App Store Connect scales them down for smaller iPhones.

1. `iphone69_01_today.png` — Your daily ritual
2. `iphone69_02_horoscope.png` — Horoscopes from the real sky
3. `iphone69_03_natal.png` — Your birth chart, decoded
4. `iphone69_04_tarot.png` — Tarot that speaks to you
5. `iphone69_05_cosmos.png` — Love, career, energy
6. `iphone69_06_ritual.png` — Move with the moon

## Banners

`docs/store/banners/`

| File | Size | Where |
|---|---|---|
| `banner_1920x1080.png` | 1920 × 1080 (16:9) | App Store **In-App Event card**, website, social posts |
| `banner_1080x1920.png` | 1080 × 1920 (9:16) | App Store **In-App Event details page**, Instagram/TikTok stories |
| `google_play_feature_1024x500.png` | 1024 × 500 | Google Play **feature graphic** (the banner on top of the Play listing) |

To regenerate after a design change: `python3 docs/store/compose.py` and `python3 docs/store/banners.py`
(they read raw simulator captures from the `BASE` folder set at the top of `compose.py`; capture new ones first).

---

## English (U.S.) — primary

**Name** (30 max)
```
Hesperis: Horoscope & Tarot
```

**Subtitle** (30 max)
```
Birth chart & moon rituals
```

**Promotional text** (170 max, can be changed any time without review)
```
Your sky, your ritual. A calm morning message, horoscopes written from today's real planets, a precise birth chart and tarot — all free.
```

**Keywords** (100 max, comma separated, no spaces)
```
astrology,zodiac,birth chart,natal,moon phase,daily,numerology,affirmation,manifest,spiritual,cards
```

**Description** (4000 max)
```
Hesperis is a calm daily companion for astrology, tarot and the moon. Every morning it brings you one gentle message built from the real sky, your sign and the card you draw — and helps you close the day with gratitude.

YOUR DAILY RITUAL
• A personal "Today's message" each morning
• Four small steps: log your mood, draw the card of the day, write your intention, close the day
• Streaks that keep you coming back to yourself

HOROSCOPES FROM THE REAL SKY
• Daily, weekly and monthly horoscopes for all 12 signs
• Written from today's actual planet positions and moon phase
• Love, career, money and wellbeing — with ratings, "do today" and "avoid" lists
• Lucky colour, number and time, plus the transit of the day

YOUR BIRTH CHART, DECODED
• Sun, Moon and Rising calculated from your birth date, time and place
• Full chart wheel with planets, houses and aspects from a precise ephemeris
• Element balance and a written reading of what your chart says about you
• Compatibility, numerology and angel numbers

TAROT THAT SPEAKS TO YOU
• All 78 cards with upright and reversed meanings
• Card of the day and classic spreads: Yes or No, Past · Present · Future, Mind · Body · Spirit, Love and Career
• Ask your own question for a deeper, personal reading

MOVE WITH THE MOON
• Live moon phase and your path from New Moon to Full Moon
• 369 and 555 intention methods, affirmations and a vision board
• Full Moon and New Moon rituals with gentle reminders

PRIVATE BY DESIGN
• Your journal stays on your phone and is never sent to our servers
• Sign in with Apple or Google only if you want your profile on a new phone
• Delete your account and data any time in Settings

FREE
Everything in Hesperis is free. Some deeper readings unlock after a short video.

Available in English, Azerbaijani, Russian and Turkish.

Hesperis is for entertainment and self-reflection. It is not a substitute for medical, legal, financial or psychological advice.

Privacy Policy: https://easiergoods.store/privacy
Terms of Use: https://easiergoods.store/terms
```

**What's New** (version 1.0.0)
```
Welcome to Hesperis — your sky, your ritual.
```

---

## Russian (optional localization)

**Name**
```
Hesperis: Гороскоп и Таро
```

**Subtitle**
```
Натальная карта и ритуалы
```

**Promotional text**
```
Твоё небо, твой ритуал. Спокойное утреннее послание, гороскопы по реальному положению планет, точная натальная карта и таро — бесплатно.
```

**Keywords**
```
астрология,гороскоп,таро,натальная карта,знак зодиака,луна,нумерология,аффирмации,ритуал
```

**Description**
```
Hesperis — спокойный ежедневный спутник для астрологии, таро и лунных ритуалов. Каждое утро он приносит одно мягкое послание, основанное на реальном небе, твоём знаке и вытянутой карте, и помогает завершить день с благодарностью.

ЕЖЕДНЕВНЫЙ РИТУАЛ
• Личное «Послание дня» каждое утро
• Четыре маленьких шага: настроение, карта дня, намерение, завершение дня
• Серии дней, которые возвращают тебя к себе

ГОРОСКОПЫ ПО РЕАЛЬНОМУ НЕБУ
• Гороскопы на день, неделю и месяц для всех 12 знаков
• Написаны по фактическому положению планет и фазе Луны
• Любовь, карьера, деньги и самочувствие — с оценками, советами «сделай» и «избегай»
• Счастливый цвет, число и время, а также транзит дня

НАТАЛЬНАЯ КАРТА
• Солнце, Луна и Асцендент по дате, времени и месту рождения
• Полная карта с планетами, домами и аспектами по точным эфемеридам
• Баланс стихий и толкование твоей карты
• Совместимость, нумерология и ангельские числа

ТАРО
• Все 78 карт с прямыми и перевёрнутыми значениями
• Карта дня и классические расклады: Да или Нет, Прошлое · Настоящее · Будущее, Разум · Тело · Дух, Любовь и Карьера
• Задай свой вопрос и получи глубокое личное толкование

В РИТМЕ ЛУНЫ
• Текущая фаза Луны и путь от новолуния к полнолунию
• Методы 369 и 555, аффирмации и доска желаний
• Ритуалы новолуния и полнолуния с мягкими напоминаниями

КОНФИДЕНЦИАЛЬНОСТЬ
• Дневник хранится только на твоём телефоне и не отправляется на наши серверы
• Вход через Apple или Google — только если хочешь перенести профиль на новый телефон
• Удаление аккаунта и данных в любой момент в настройках

БЕСПЛАТНО
Всё в Hesperis бесплатно. Некоторые глубокие толкования открываются после короткого видео.

Языки: английский, азербайджанский, русский и турецкий.

Hesperis предназначен для развлечения и самопознания и не заменяет медицинские, юридические, финансовые или психологические консультации.

Политика конфиденциальности: https://easiergoods.store/ru/privacy
Условия использования: https://easiergoods.store/ru/terms
```

---

## Turkish (optional localization)

**Name**
```
Hesperis: Burç ve Tarot
```

**Subtitle**
```
Doğum haritası ve ay ritüeli
```

**Promotional text**
```
Senin gökyüzün, senin ritüelin. Sakin bir sabah mesajı, gerçek gezegen konumlarından yazılan burç yorumları, doğum haritası ve tarot — ücretsiz.
```

**Keywords**
```
astroloji,burç,tarot,doğum haritası,yükselen,ay evresi,numeroloji,olumlama,ritüel,fal
```

**Description**
```
Hesperis; astroloji, tarot ve ay için sakin bir günlük yol arkadaşıdır. Her sabah gerçek gökyüzüne, burcuna ve çektiğin karta göre hazırlanan yumuşak bir mesaj getirir ve günü minnettarlıkla kapatmana yardım eder.

GÜNLÜK RİTÜELİN
• Her sabah kişisel "Bugünün mesajı"
• Dört küçük adım: ruh halini kaydet, günün kartını çek, niyetini yaz, günü kapat
• Seni kendine geri getiren seriler

GERÇEK GÖKYÜZÜNDEN BURÇ YORUMLARI
• 12 burç için günlük, haftalık ve aylık yorumlar
• Gezegenlerin gerçek konumuna ve ay evresine göre yazılır
• Aşk, kariyer, para ve sağlık — puanlar, "bugün yap" ve "kaçın" listeleriyle
• Şanslı renk, sayı ve saat, ayrıca günün transiti

DOĞUM HARİTAN
• Doğum tarihi, saati ve yerine göre Güneş, Ay ve Yükselen
• Hassas efemerisle gezegenler, evler ve açılarla tam harita
• Element dengesi ve haritanın yazılı yorumu
• Uyum, numeroloji ve melek sayıları

TAROT
• 78 kartın düz ve ters anlamları
• Günün kartı ve klasik açılımlar: Evet ya da Hayır, Geçmiş · Şimdi · Gelecek, Zihin · Beden · Ruh, Aşk ve Kariyer
• Kendi sorunu sor, daha derin ve kişisel bir yorum al

AYIN RİTMİNDE
• Canlı ay evresi ve Yeni Ay'dan Dolunay'a yolun
• 369 ve 555 niyet yöntemleri, olumlamalar ve hayal panosu
• Yeni Ay ve Dolunay ritüelleri, nazik hatırlatmalarla

GİZLİLİK
• Günlüğün yalnızca telefonunda kalır, sunucularımıza gönderilmez
• Apple veya Google ile giriş yalnızca profilini yeni telefona taşımak istersen
• Hesabını ve verilerini ayarlardan istediğin zaman silebilirsin

ÜCRETSİZ
Hesperis'teki her şey ücretsizdir. Bazı derin yorumlar kısa bir videodan sonra açılır.

Diller: İngilizce, Azerbaycanca, Rusça ve Türkçe.

Hesperis eğlence ve kendini tanıma amaçlıdır; tıbbi, hukuki, finansal veya psikolojik tavsiyenin yerini tutmaz.

Gizlilik Politikası: https://easiergoods.store/tr/privacy
Kullanım Koşulları: https://easiergoods.store/tr/terms
```

---

## App Review Information (notes for Apple)

```
No login is required: the app creates an anonymous account on first launch. Sign in with Apple / Google is optional (Settings → Account) and only links the profile for use on another device.

All features are free. Some longer AI readings (tarot "Deeper reading", dream and chart readings) unlock after rewarded video ads from Google AdMob. The AdMob account is newly approved, so an ad may occasionally not be available ("no video right now"); the rest of the app works without it.

Journal entries are stored only on the device. Account deletion: Me → Settings → Delete account.
```
