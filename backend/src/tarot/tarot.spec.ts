import { generateKeyPairSync, sign } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { AdMobVerifier } from '../ads/admob.verifier.js';
import { deck, isCardId } from './tarot.content.js';
import { validateReading } from './tarot.interpreter.js';

describe('tarot content', () => {
  it('matches the app deck (78 cards, same ids and names)', () => {
    expect(deck('az').size).toBe(78);
    expect(deck('az').get('cups_03')!.name).toBe('Kubokların Üçlüyü');
    expect(deck('en').get('cups_03')!.name).toBe('Three of Cups');
    expect(deck('ru').get('major_00')!.name).toBe('The Fool');
    expect(isCardId('wands_14')).toBe(true);
    expect(isCardId('wands_15')).toBe(false);
  });

  it('is the same file the app ships', () => {
    const app = resolve(process.cwd(), '../mobile/assets/content/tarot');
    if (!existsSync(app)) return; // backend deployed alone
    for (const l of ['az', 'en']) {
      expect(readFileSync(resolve('content/tarot', `${l}.json`), 'utf8')).toBe(
        readFileSync(resolve(app, `${l}.json`), 'utf8'),
      );
    }
  });
});

describe('deep reading validation', () => {
  const input = {
    spread: 'ppf' as const,
    cards: [
      { id: 'major_16', reversed: false },
      { id: 'cups_03', reversed: true },
      { id: 'major_17', reversed: false },
    ],
    question: 'İşimi dəyişməliyəm?',
    language: 'az' as const,
  };
  const drawn = input.cards.map((c) => deck('az').get(c.id)!);
  const card = {
    title: 'Qüllə keçmişdə',
    body: 'Bu kart sənə dəyişikliyin gücünü xatırladır.',
  };
  const answer = (
    overview: string,
    extra: Partial<Record<string, unknown>> = {},
  ) => ({
    overview,
    cards: [card, card, card],
    advice: 'Bu həftə özünə vaxt ayır.',
    answer: 'Kartlar sənə səbirli olmağı deyir.',
    ...extra,
  });

  it('accepts a reading built from the drawn cards', () => {
    expect(
      validateReading(
        answer('Qüllə, Kubokların Üçlüyü və Ulduz sənə yeni yol göstərir.'),
        input,
        drawn,
      ),
    ).toEqual([]);
  });

  it('rejects a card that was not drawn, missing parts and the wrong language', () => {
    expect(
      validateReading(answer('Sehrbaz sənə güc verir.'), input, drawn),
    ).toContain('mentions Sehrbaz, which was not drawn');
    expect(
      validateReading(answer('Yol açılır.', { answer: '' }), input, drawn),
    ).toContain('answer to the question is missing');
    expect(
      validateReading(answer('ok', { cards: [card] }), input, drawn),
    ).toContain('cards must have exactly 3 items');
    expect(
      validateReading(answer('The cards speak of change.'), input, drawn),
    ).toContain('text is not in Azerbaijani');
  });
});

describe('AdMob server-side verification', () => {
  const { privateKey, publicKey } = generateKeyPairSync('ec', {
    namedCurve: 'prime256v1',
  });
  const verifier = new AdMobVerifier();
  verifier.setKeysForTesting(new Map([['1234', publicKey]]));
  const query = (msg: string, key = privateKey) =>
    `${msg}&signature=${sign('sha256', Buffer.from(msg), key).toString('base64url')}&key_id=1234`;
  const msg =
    'ad_network=5450213213286189855&ad_unit=1234567890&custom_data=reading-1&reward_amount=1&reward_item=Reward&timestamp=1700000000000&transaction_id=tx-1&user_id=user-1';

  it('accepts a callback signed by the published key', async () => {
    await expect(verifier.verify(query(msg))).resolves.toEqual({
      transactionId: 'tx-1',
      userId: 'user-1',
      customData: 'reading-1',
      adUnit: '1234567890',
    });
  });

  it('accepts encoded values signed in their decoded form (insights)', async () => {
    // AdMob sends `custom_data=i%3A<id>` but signs `custom_data=i:<id>`.
    const signedText = msg.replace(
      'custom_data=reading-1',
      'custom_data=i:abc',
    );
    const signature = sign('sha256', Buffer.from(signedText), privateKey);
    const sent = `${signedText.replace('i:abc', 'i%3Aabc')}&signature=${signature.toString('base64url')}&key_id=1234`;
    await expect(verifier.verify(sent)).resolves.toMatchObject({
      customData: 'i:abc',
    });
    const tampered = sent.replace('i%3Aabc', 'i%3Aabd');
    await expect(verifier.verify(tampered)).resolves.toBeNull();
  });

  it('rejects tampered or foreign-signed callbacks', async () => {
    const tampered = query(msg).replace('user_id=user-1', 'user_id=user-2');
    await expect(verifier.verify(tampered)).resolves.toBeNull();
    const other = generateKeyPairSync('ec', {
      namedCurve: 'prime256v1',
    }).privateKey;
    await expect(verifier.verify(query(msg, other))).resolves.toBeNull();
    await expect(verifier.verify(msg)).resolves.toBeNull();
  });
});
