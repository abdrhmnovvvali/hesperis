import { type INestApplication, UnauthorizedException } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { ThrottlerStorage } from '@nestjs/throttler';
import request from 'supertest';
import { inject, vi } from 'vitest';

describe('Hesperis API (e2e, real PostgreSQL)', () => {
  let app: INestApplication;
  let http: ReturnType<typeof request>;
  // Writes a fixed deep reading instead of calling the AI.
  let interpretations = 0;
  const fakeInterpreter = {
    enabled: true,
    interpret: () => {
      interpretations++;
      return Promise.resolve({
        overview: 'Kartlar dəyişikliyi göstərir.',
        cards: ['Keçmiş', 'İndi', 'Gələcək'].map((position) => ({
          position,
          title: 't',
          body: 'b',
        })),
        advice: 'Səbirli ol.',
        answer: null,
      });
    },
  };
  // Writes a fixed analysis instead of calling the AI; remembers prompts.
  const insightPrompts: string[] = [];
  const fakeInsightWriter = {
    enabled: true,
    write: (spec: { prompt: string }) => {
      insightPrompts.push(spec.prompt);
      return Promise.resolve({
        title: 'Yuxunun mənası',
        summary: 'Bu, daxili dəyişikliyə işarə edə bilər.',
        sections: [1, 2, 3].map((n) => ({ heading: `Hissə ${n}`, body: 'b' })),
        advice: 'Özünə vaxt ayır.',
      });
    },
  };
  // Records pushes instead of calling FCM; "dead-..." tokens are rejected.
  const pushed: {
    token: string;
    content: { type: string; title: string; route: string };
  }[] = [];
  const fakePush = {
    enabled: true,
    send: (messages: typeof pushed) => {
      pushed.push(...messages);
      return Promise.resolve({
        sent: messages.length,
        invalidTokens: messages
          .filter((m) => m.token.startsWith('dead-'))
          .map((m) => m.token),
      });
    },
  };

  beforeAll(async () => {
    Object.assign(process.env, {
      NODE_ENV: 'test',
      DATABASE_URL: inject('databaseUrl'),
      JWT_ACCESS_SECRET: 'e2e-secret-that-is-definitely-longer-than-32-chars',
      JWT_ACCESS_TTL: '900',
      REFRESH_TTL_DAYS: '60',
      // Never call the real AI from tests (the local .env may have a key).
      ANTHROPIC_API_KEY: '',
      ADS_TRUST_CLIENT: 'true',
    });
    // Imported after env is set: ConfigModule validates at import time.
    const { AppModule } = await import('../src/app.module.js');
    const { configureApp } = await import('../src/app.setup.js');
    const { IdTokenVerifier } =
      await import('../src/auth/social/id-token.verifier.js');
    // Real Apple / Google keys can't sign test tokens: "fake:<provider>:<sub>"
    // stands for a verified identity token.
    const fakeVerifier = {
      isEnabled: () => true,
      verify: (provider: string, idToken: string) => {
        const [fake, p, subject] = idToken.split(':');
        if (fake !== 'fake' || p !== provider) {
          throw new UnauthorizedException('Invalid identity token');
        }
        return Promise.resolve({
          provider,
          subject,
          email: `${subject}@example.com`,
        });
      },
    };
    const { PushSender } = await import('../src/notifications/push.sender.js');
    const { TarotInterpreter } =
      await import('../src/tarot/tarot.interpreter.js');
    const { InsightWriter } = await import('../src/insights/insight.writer.js');
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    })
      .overrideProvider(IdTokenVerifier)
      .useValue(fakeVerifier)
      .overrideProvider(PushSender)
      .useValue(fakePush)
      .overrideProvider(TarotInterpreter)
      .useValue(fakeInterpreter)
      .overrideProvider(InsightWriter)
      .useValue(fakeInsightWriter)
      // The suite makes more /auth calls than the per-IP limit allows.
      .overrideProvider(ThrottlerStorage)
      .useValue({
        increment: () =>
          Promise.resolve({
            totalHits: 1,
            timeToExpire: 60,
            isBlocked: false,
            timeToBlockExpire: 0,
          }),
      })
      .compile();
    app = moduleRef.createNestApplication();
    configureApp(app, { docs: false });
    await app.init();
    http = request(app.getHttpServer());
  });

  afterAll(async () => {
    await app?.close();
  });

  const signIn = async () => {
    const res = await http
      .post('/api/v1/auth/anonymous')
      .send({ deviceId: 'e2e' })
      .expect(201);
    return res.body as {
      accessToken: string;
      refreshToken: string;
      userId: string;
    };
  };

  it('reports health', async () => {
    await http
      .get('/api/v1/health')
      .expect(200, { status: 'ok', database: 'up' });
  });

  it('rejects protected routes without a token', async () => {
    await http.get('/api/v1/me').expect(401);
    await http
      .get('/api/v1/me')
      .set('authorization', 'Bearer not-a-jwt')
      .expect(401);
  });

  it('creates an anonymous account and manages the profile', async () => {
    const { accessToken, userId } = await signIn();
    const auth = { authorization: `Bearer ${accessToken}` };

    const empty = await http.get('/api/v1/me').set(auth).expect(200);
    expect(empty.body).toMatchObject({
      id: userId,
      premium: false,
      profile: null,
    });

    const profile = {
      name: 'Nərmin',
      birthDate: '1997-11-14',
      birthTime: '06:40',
      birthPlace: 'Bakı',
      interests: ['love', 'growth'],
      relationship: 'single',
      language: 'az',
    };
    await http.put('/api/v1/me/profile').set(auth).send(profile).expect(200);
    const me = await http.get('/api/v1/me').set(auth).expect(200);
    expect(me.body.profile).toMatchObject(profile);
  });

  it('validates profile input strictly', async () => {
    const { accessToken } = await signIn();
    const res = await http
      .put('/api/v1/me/profile')
      .set('authorization', `Bearer ${accessToken}`)
      .send({
        name: 'A',
        birthDate: '1997-02-30',
        birthTime: '25:00',
        interests: ['fame'],
        extra: true,
      })
      .expect(400);
    expect(res.body.message.join(' ')).toMatch(
      /birthDate|birthTime|interests|extra/,
    );
  });

  it('rotates refresh tokens and revokes the family on reuse', async () => {
    const first = await signIn();
    const rotated = await http
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: first.refreshToken })
      .expect(200);
    expect(rotated.body.refreshToken).not.toBe(first.refreshToken);

    // Replaying the old token = theft signal: both tokens die.
    await http
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: first.refreshToken })
      .expect(401);
    await http
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: rotated.body.refreshToken })
      .expect(401);
  });

  it('logs out by revoking the refresh token', async () => {
    const { refreshToken } = await signIn();
    await http.post('/api/v1/auth/logout').send({ refreshToken }).expect(204);
    await http.post('/api/v1/auth/refresh').send({ refreshToken }).expect(401);
  });

  it('serves cached, deterministic horoscopes', async () => {
    const { accessToken } = await signIn();
    const auth = { authorization: `Bearer ${accessToken}` };
    const url =
      '/api/v1/horoscopes/scorpio?period=week&date=2026-11-19&lang=az';

    const a = await http.get(url).set(auth).expect(200);
    expect(a.body).toMatchObject({
      sign: 'scorpio',
      period: 'week',
      periodStart: '2026-11-16',
      language: 'az',
      generator: 'sample',
    });
    expect(a.body.sections.love.headline).toEqual(expect.any(String));

    // Same week, different day → same cached reading.
    const b = await http
      .get('/api/v1/horoscopes/scorpio?period=week&date=2026-11-22&lang=az')
      .set(auth)
      .expect(200);
    expect(b.body).toEqual(a.body);

    await http.get('/api/v1/horoscopes/dragon').set(auth).expect(400);
  });

  it('computes natal charts, the sky and the monthly calendar', async () => {
    const { accessToken } = await signIn();
    const auth = { authorization: `Bearer ${accessToken}` };

    const chart = await http
      .post('/api/v1/astro/natal')
      .set(auth)
      .send({
        birthDate: '1997-11-14',
        birthTime: '06:40',
        latitude: 40.37767,
        longitude: 49.89201,
        timezone: 'Asia/Baku',
      })
      .expect(200);
    expect(chart.body).toMatchObject({
      utc: '1997-11-14T02:40:00.000Z',
      timeKnown: true,
      placeKnown: true,
      houseSystem: 'placidus',
      ascendant: { sign: 'scorpio' },
    });
    expect(chart.body.planets).toHaveLength(10);
    expect(chart.body.houses).toHaveLength(12);

    const noTime = await http
      .post('/api/v1/astro/natal')
      .set(auth)
      .send({ birthDate: '1997-11-14' })
      .expect(200);
    expect(noTime.body).toMatchObject({
      timeKnown: false,
      ascendant: null,
      houses: null,
    });

    // No place: the client's UTC offset (Baku was UTC+4 in Nov 1997) sets the instant.
    const offset = await http
      .post('/api/v1/astro/natal')
      .set(auth)
      .send({
        birthDate: '1997-11-14',
        birthTime: '06:40',
        utcOffsetMinutes: 240,
      })
      .expect(200);
    expect(offset.body).toMatchObject({
      utc: '1997-11-14T02:40:00.000Z',
      placeKnown: false,
      houses: null,
    });

    await http
      .post('/api/v1/astro/natal')
      .set(auth)
      .send({ birthDate: '1997-11-14', latitude: 40 })
      .expect(400);
    await http
      .post('/api/v1/astro/natal')
      .set(auth)
      .send({
        birthDate: '1997-11-14',
        latitude: 40,
        longitude: 49,
        timezone: 'Mars/Base',
      })
      .expect(400);

    const sky = await http
      .get('/api/v1/astro/sky?at=2026-11-22')
      .set(auth)
      .expect(200);
    expect(sky.body.retrogrades).toEqual(['saturn', 'uranus', 'neptune']);
    expect(sky.body.moon).toMatchObject({ sign: 'taurus' });

    const cal = await http
      .get('/api/v1/astro/calendar?month=2026-11')
      .set(auth)
      .expect(200);
    expect(cal.body.events).toEqual(
      expect.arrayContaining([
        expect.objectContaining({ type: 'fullMoon', sign: 'gemini' }),
      ]),
    );
    await http
      .get('/api/v1/astro/calendar?month=2026-13')
      .set(auth)
      .expect(400);
    await http.get('/api/v1/astro/sky').expect(401);
  });

  it('builds the chart and transits from the stored profile', async () => {
    const { accessToken } = await signIn();
    const auth = { authorization: `Bearer ${accessToken}` };
    await http.get('/api/v1/me/chart').set(auth).expect(404);

    await http
      .put('/api/v1/me/profile')
      .set(auth)
      .send({
        name: 'Aysel',
        birthDate: '1997-11-14',
        birthTime: '06:40',
        latitude: 40.37767,
        longitude: 49.89201,
        timezone: 'Asia/Baku',
      })
      .expect(200);
    const chart = await http.get('/api/v1/me/chart').set(auth).expect(200);
    expect(chart.body.ascendant.sign).toBe('scorpio');

    const transits = await http
      .get('/api/v1/me/transits?at=2026-11-22')
      .set(auth)
      .expect(200);
    expect(transits.body.planets[0]).toMatchObject({
      planet: 'sun',
      natalHouse: 1,
    });
    expect(transits.body.aspects[0]).toMatchObject({
      a: 'saturn',
      b: 'natal.venus',
      type: 'square',
    });
  });

  it('searches birth places in any spelling', async () => {
    const { accessToken } = await signIn();
    const auth = { authorization: `Bearer ${accessToken}` };
    const { PrismaService } = await import('../src/prisma/prisma.service.js');
    const prisma = app.get(PrismaService);
    await prisma.place.createMany({
      data: [
        {
          id: 587084,
          name: 'Baku',
          aliases: ['Baku', 'Baki', 'Bakı', 'Баку'],
          search: '|baku|baki|баку|',
          country: 'AZ',
          admin1: 'Baki',
          latitude: 40.37767,
          longitude: 49.89201,
          timezone: 'Asia/Baku',
          population: 2351300,
        },
        {
          id: 147105,
          name: 'Shusha',
          aliases: ['Shusha', 'Şuşa', 'Шуша'],
          search: '|shusha|susa|шуша|',
          country: 'AZ',
          admin1: 'Shusha',
          latitude: 39.76006,
          longitude: 46.74989,
          timezone: 'Asia/Baku',
          population: 19400,
        },
      ],
    });

    const baku = await http
      .get('/api/v1/places/search')
      .query({ q: 'Bakı', lang: 'az' })
      .set(auth)
      .expect(200);
    expect(baku.body[0]).toMatchObject({
      name: 'Bakı',
      country: 'Azərbaycan',
      timezone: 'Asia/Baku',
      latitude: 40.37767,
    });

    const ru = await http
      .get('/api/v1/places/search')
      .query({ q: 'бак', lang: 'ru' })
      .set(auth)
      .expect(200);
    expect(ru.body[0]).toMatchObject({ name: 'Баку', country: 'Азербайджан' });

    const shusha = await http
      .get('/api/v1/places/search')
      .query({ q: 'şuş' })
      .set(auth)
      .expect(200);
    expect(shusha.body.map((p: { name: string }) => p.name)).toEqual(['Şuşa']);

    // Wildcards are folded away, not interpreted.
    const wild = await http
      .get('/api/v1/places/search')
      .query({ q: '%%' })
      .set(auth)
      .expect(200);
    expect(wild.body).toEqual([]);
    await http
      .get('/api/v1/places/search')
      .query({ q: 'b' })
      .set(auth)
      .expect(400);
  });

  it('signs in with Apple / Google and links them to an account', async () => {
    const social = (provider: string, sub: string) => ({
      provider,
      idToken: `fake:${provider}:${sub}-padding-padding`,
      nonce: 'n',
    });

    // Link Apple to an anonymous account that has a profile.
    const anon = await signIn();
    const auth = { authorization: `Bearer ${anon.accessToken}` };
    await http
      .put('/api/v1/me/profile')
      .set(auth)
      .send({ name: 'Aysel', birthDate: '1997-11-14' })
      .expect(200);
    const linked = await http
      .post('/api/v1/me/identities')
      .set(auth)
      .send(social('apple', 'a1'))
      .expect(200);
    expect(linked.body).toEqual([
      expect.objectContaining({
        provider: 'apple',
        email: 'a1-padding-padding@example.com',
      }),
    ]);
    // Linking the same identity again is idempotent.
    await http
      .post('/api/v1/me/identities')
      .set(auth)
      .send(social('apple', 'a1'))
      .expect(200);

    // "Another device": signing in with Apple returns the same account.
    const restored = await http
      .post('/api/v1/auth/social')
      .send({ ...social('apple', 'a1'), deviceId: 'phone-2' })
      .expect(200);
    expect(restored.body).toMatchObject({
      userId: anon.userId,
      isNewUser: false,
      hasProfile: true,
    });
    const me = await http
      .get('/api/v1/me')
      .set('authorization', `Bearer ${restored.body.accessToken}`)
      .expect(200);
    expect(me.body.profile.name).toBe('Aysel');

    // An unknown identity gets a fresh account without a profile.
    const fresh = await http
      .post('/api/v1/auth/social')
      .send(social('google', 'g1'))
      .expect(200);
    expect(fresh.body).toMatchObject({ isNewUser: true, hasProfile: false });
    expect(fresh.body.userId).not.toBe(anon.userId);

    // That Google identity can't be linked to the first account (409), and
    // a second Apple identity can't be added next to the first one.
    const conflict = await http
      .post('/api/v1/me/identities')
      .set(auth)
      .send(social('google', 'g1'))
      .expect(409);
    expect(conflict.body.code).toBe('identity_in_use');
    const second = await http
      .post('/api/v1/me/identities')
      .set(auth)
      .send(social('apple', 'a2'))
      .expect(409);
    expect(second.body.code).toBe('provider_already_linked');

    // Bad tokens and providers are rejected.
    await http
      .post('/api/v1/auth/social')
      .send({ provider: 'apple', idToken: 'not-a-real-identity-token-at-all' })
      .expect(401);
    await http
      .post('/api/v1/auth/social')
      .send({
        provider: 'facebook',
        idToken: 'fake:facebook:x-padding-padding',
      })
      .expect(400);

    // Unlinking makes the identity free again.
    await http.delete('/api/v1/me/identities/apple').set(auth).expect(204);
    await http.delete('/api/v1/me/identities/apple').set(auth).expect(404);
    await http.get('/api/v1/me/identities').set(auth).expect(200, []);
    const again = await http
      .post('/api/v1/auth/social')
      .send(social('apple', 'a1'))
      .expect(200);
    expect(again.body.isNewUser).toBe(true);
  });

  it('registers devices and sends notifications at local time', async () => {
    const { NotificationScheduler } =
      await import('../src/notifications/notification.scheduler.js');
    const scheduler = app.get(NotificationScheduler);
    const { accessToken } = await signIn();
    const auth = { authorization: `Bearer ${accessToken}` };
    const token = 'fcm-token-aaaaaaaaaaaaaaaaaaaaaaaa';

    await http
      .put('/api/v1/me/profile')
      .set(auth)
      .send({
        name: 'Aysel Məmmədova',
        birthDate: '1997-11-14',
        language: 'az',
      })
      .expect(200);
    await http
      .put('/api/v1/me/devices')
      .set(auth)
      .send({ token, platform: 'ios' })
      .expect(204);
    await http
      .put('/api/v1/me/devices')
      .set(auth)
      .send({
        token: 'dead-token-aaaaaaaaaaaaaaaaaaaaaaaa',
        platform: 'android',
      })
      .expect(204);
    await http
      .put('/api/v1/me/devices')
      .set(auth)
      .send({ token, platform: 'web' })
      .expect(400);

    const defaults = await http
      .get('/api/v1/me/notifications')
      .set(auth)
      .expect(200);
    expect(defaults.body).toEqual({
      morning: true,
      morningTime: '08:30',
      evening: true,
      eveningTime: '21:30',
      moon: true,
      retrograde: false,
      timezone: 'UTC',
      language: 'az',
    });
    const updated = await http
      .patch('/api/v1/me/notifications')
      .set(auth)
      .send({ timezone: 'Asia/Baku', retrograde: true })
      .expect(200);
    expect(updated.body).toMatchObject({
      timezone: 'Asia/Baku',
      retrograde: true,
      morning: true,
    });
    await http
      .patch('/api/v1/me/notifications')
      .set(auth)
      .send({ morningTime: '8:30' })
      .expect(400);
    await http
      .patch('/api/v1/me/notifications')
      .set(auth)
      .send({ timezone: 'Mars/Base' })
      .expect(400);

    // 2026-11-24 04:35 UTC = 08:35 in Baku: the morning push (and that day's
    // Full Moon in Gemini) goes to both devices, once.
    pushed.length = 0;
    await scheduler.tick(new Date('2026-11-24T04:35:00Z'));
    const types = pushed
      .filter((p) => p.token === token)
      .map((p) => p.content.type);
    expect(types.sort()).toEqual(['moon', 'morning']);
    const morning = pushed.find((p) => p.content.type === 'morning')!;
    expect(morning.content.route).toBe('/cosmos/horoscope');
    expect(
      pushed.find((p) => p.content.type === 'moon')!.content.title,
    ).toContain('Tam Ay');

    pushed.length = 0;
    await scheduler.tick(new Date('2026-11-24T04:40:00Z'));
    expect(pushed).toEqual([]);

    // The rejected token was dropped; evening goes to the live one only.
    await scheduler.tick(new Date('2026-11-24T17:31:00Z'));
    expect(pushed.map((p) => [p.token, p.content.type])).toEqual([
      [token, 'evening'],
    ]);

    // Turned off → nothing.
    await http
      .patch('/api/v1/me/notifications')
      .set(auth)
      .send({ morning: false, moon: false })
      .expect(200);
    pushed.length = 0;
    await scheduler.tick(new Date('2026-11-25T04:35:00Z'));
    expect(pushed).toEqual([]);

    await http
      .delete('/api/v1/me/devices')
      .set(auth)
      .send({ token })
      .expect(204);
  });

  it('locks the deep tarot reading until 3 ads or Premium', async () => {
    const { AdMobVerifier } = await import('../src/ads/admob.verifier.js');
    const { generateKeyPairSync, sign } = await import('node:crypto');
    const { accessToken, userId } = await signIn();
    const auth = { authorization: `Bearer ${accessToken}` };
    const spread = {
      spread: 'ppf',
      cards: [
        { id: 'major_16', reversed: false },
        { id: 'cups_03', reversed: true },
        { id: 'major_17', reversed: false },
      ],
      language: 'az',
    };

    const created = await http
      .post('/api/v1/tarot/readings')
      .set(auth)
      .send(spread)
      .expect(201);
    expect(created.body).toMatchObject({
      unlocked: false,
      adsWatched: 0,
      adsRequired: 3,
      deep: null,
    });
    const id = created.body.id as string;
    // Written ahead in the background, before anyone unlocks it.
    await vi.waitFor(() => expect(interpretations).toBe(1));
    const locked = await http
      .post(`/api/v1/tarot/readings/${id}/deep`)
      .set(auth)
      .expect(403);
    expect(locked.body).toMatchObject({
      code: 'locked',
      adsWatched: 0,
      adsRequired: 3,
    });

    // Bad input and someone else's reading.
    await http
      .post('/api/v1/tarot/readings')
      .set(auth)
      .send({
        ...spread,
        cards: [spread.cards[0], spread.cards[0], spread.cards[1]],
      })
      .expect(400);
    await http
      .post('/api/v1/tarot/readings')
      .set(auth)
      .send({
        ...spread,
        cards: [{ id: 'major_99', reversed: false }, ...spread.cards.slice(1)],
      })
      .expect(400);
    const stranger = await signIn();
    await http
      .get(`/api/v1/tarot/readings/${id}`)
      .set('authorization', `Bearer ${stranger.accessToken}`)
      .expect(404);

    // Two dev rewards (one replayed) + one signed AdMob callback = 3 → open.
    const reward = (tx: string) =>
      http
        .post(`/api/v1/tarot/readings/${id}/ad-reward`)
        .set(auth)
        .send({ transactionId: tx });
    await reward('tx-one-aaaa').expect(200);
    const replay = await reward('tx-one-aaaa').expect(200);
    expect(replay.body.adsWatched).toBe(1);
    await reward('tx-two-aaaa').expect(200);

    const { privateKey, publicKey } = generateKeyPairSync('ec', {
      namedCurve: 'prime256v1',
    });
    app.get(AdMobVerifier).setKeysForTesting(new Map([['77', publicKey]]));
    const msg = `ad_network=1&ad_unit=2&custom_data=${id}&reward_amount=1&reward_item=r&timestamp=1&transaction_id=admob-tx-1&user_id=${userId}`;
    const signature = sign('sha256', Buffer.from(msg), privateKey).toString(
      'base64url',
    );
    await http
      .get(`/api/v1/ads/admob/ssv?${msg}&signature=${signature}&key_id=77`)
      .expect(200);
    await http
      .get(`/api/v1/ads/admob/ssv?${msg}&signature=AAAA&key_id=77`)
      .expect(400);

    const open = await http
      .get(`/api/v1/tarot/readings/${id}`)
      .set(auth)
      .expect(200);
    expect(open.body).toMatchObject({
      unlocked: true,
      unlockedBy: 'ads',
      adsWatched: 3,
    });

    const deep = await http
      .post(`/api/v1/tarot/readings/${id}/deep`)
      .set(auth)
      .expect(200);
    expect(deep.body.overview).toBe('Kartlar dəyişikliyi göstərir.');
    await http.post(`/api/v1/tarot/readings/${id}/deep`).set(auth).expect(200);
    expect(interpretations).toBe(1); // written once, then cached

    // Premium opens any reading without ads.
    const premiumReading = await http
      .post('/api/v1/tarot/readings')
      .set(auth)
      .send(spread)
      .expect(201);
    const { PrismaService } = await import('../src/prisma/prisma.service.js');
    await app
      .get(PrismaService)
      .entitlement.create({ data: { userId, premium: true } });
    const again = await http
      .get(`/api/v1/tarot/readings/${premiumReading.body.id}`)
      .set(auth)
      .expect(200);
    expect(again.body).toMatchObject({ unlocked: true, unlockedBy: 'premium' });
    await http
      .post(`/api/v1/tarot/readings/${premiumReading.body.id}/deep`)
      .set(auth)
      .expect(200);
  });

  it('interprets dreams privately: 1 free a day, then ads or Premium', async () => {
    const { PrismaService } = await import('../src/prisma/prisma.service.js');
    const prisma = app.get(PrismaService);
    const { accessToken, userId } = await signIn();
    const auth = { authorization: `Bearer ${accessToken}` };
    const dream = 'Uçurdum, sonra dənizə düşdüm və qorxmadım.';

    const first = await http
      .post('/api/v1/insights')
      .set(auth)
      .send({ kind: 'dream', language: 'az', text: dream })
      .expect(201);
    expect(first.body).toMatchObject({
      kind: 'dream',
      unlocked: true,
      unlockedBy: 'free',
    });
    const text = await http
      .post(`/api/v1/insights/${first.body.id}/result`)
      .set(auth)
      .send({})
      .expect(200);
    expect(text.body.title).toBe('Yuxunun mənası');
    expect(insightPrompts.at(-1)).toContain(dream);

    // The second dream today is locked; 3 videos open it.
    const second = await http
      .post('/api/v1/insights')
      .set(auth)
      .send({ kind: 'dream', language: 'az', text: dream })
      .expect(201);
    expect(second.body).toMatchObject({ unlocked: false, adsRequired: 3 });
    const id = second.body.id as string;
    const locked = await http
      .post(`/api/v1/insights/${id}/result`)
      .set(auth)
      .send({ text: dream })
      .expect(403);
    expect(locked.body).toMatchObject({ code: 'locked', adsWatched: 0 });
    for (const tx of ['dream-tx-1', 'dream-tx-2', 'dream-tx-3'])
      await http
        .post(`/api/v1/insights/${id}/ad-reward`)
        .set(auth)
        .send({ transactionId: tx })
        .expect(200);
    await http
      .post(`/api/v1/insights/${id}/result`)
      .set(auth)
      .send({ text: dream })
      .expect(200);

    // The dream is never stored.
    const rows = await prisma.insight.findMany({ where: { userId } });
    expect(JSON.stringify(rows)).not.toContain('dənizə');
    expect(await prisma.insightText.count({ where: { kind: 'dream' } })).toBe(
      0,
    );

    // Too short, someone else's.
    await http
      .post('/api/v1/insights')
      .set(auth)
      .send({ kind: 'dream', language: 'az', text: 'qısa' })
      .expect(400);
    const stranger = await signIn();
    await http
      .get(`/api/v1/insights/${id}`)
      .set('authorization', `Bearer ${stranger.accessToken}`)
      .expect(404);
  });

  it('shares compatibility, numerology and natal texts, written ahead', async () => {
    const { accessToken, userId } = await signIn();
    const auth = { authorization: `Bearer ${accessToken}` };
    const ask = (body: object) =>
      http
        .post('/api/v1/insights')
        .set(auth)
        .send({ language: 'en', ...body });

    const before = insightPrompts.length;
    const compat = await ask({
      kind: 'compatibility',
      sign: 'leo',
      partnerSign: 'scorpio',
      mode: 'love',
    }).expect(201);
    expect(compat.body).toMatchObject({ unlocked: false, adsWatched: 0 });
    // Asking again returns the same analysis (its unlock is kept).
    const again = await ask({
      kind: 'compatibility',
      sign: 'leo',
      partnerSign: 'scorpio',
      mode: 'love',
    }).expect(201);
    expect(again.body.id).toBe(compat.body.id);
    await vi.waitFor(() => expect(insightPrompts.length).toBe(before + 1));
    expect(insightPrompts.at(-1)).toContain('Scorpio');

    await ask({ kind: 'compatibility', sign: 'leo', mode: 'love' }).expect(400);
    await ask({
      kind: 'numerology',
      lifePath: 10,
      birthday: 3,
      personalYear: 9,
    }).expect(400);
    const numbers = await ask({
      kind: 'numerology',
      lifePath: 22,
      birthday: 3,
      personalYear: 9,
    }).expect(201);

    // Natal needs a birth profile.
    const { PrismaService } = await import('../src/prisma/prisma.service.js');
    const prisma = app.get(PrismaService);
    const natalTexts = () =>
      prisma.insightText.count({ where: { kind: 'natal' } });
    await vi.waitFor(async () => {
      const n = await natalTexts();
      await new Promise((r) => setTimeout(r, 100));
      expect(await natalTexts()).toBe(n); // earlier tests' writes settled
    });
    const natalBefore = await natalTexts();
    await ask({ kind: 'natal' }).expect(404);
    await http
      .put('/api/v1/me/profile')
      .set(auth)
      .send({ name: 'Ali', birthDate: '1997-11-14', language: 'en' })
      .expect(200);
    const natal = await ask({ kind: 'natal' }).expect(201);
    expect(natal.body.kind).toBe('natal');
    // Written once, ahead (profile save and the request share one write).
    await vi.waitFor(async () =>
      expect(await natalTexts()).toBe(natalBefore + 1),
    );

    // Premium opens them; the shared text is not written twice.
    await prisma.entitlement.create({ data: { userId, premium: true } });
    const count = insightPrompts.length;
    const text = await http
      .post(`/api/v1/insights/${numbers.body.id}/result`)
      .set(auth)
      .send({})
      .expect(200);
    expect(text.body.sections).toHaveLength(3);
    await http
      .post(`/api/v1/insights/${compat.body.id}/result`)
      .set(auth)
      .send({})
      .expect(200);
    expect(insightPrompts.length).toBe(count);
  });

  it('deletes the account and treats its token as signed out', async () => {
    const { accessToken, refreshToken } = await signIn();
    const auth = { authorization: `Bearer ${accessToken}` };
    await http.delete('/api/v1/me').set(auth).expect(204);
    await http.get('/api/v1/me').set(auth).expect(401);
    await http.post('/api/v1/auth/refresh').send({ refreshToken }).expect(401);
  });
});
