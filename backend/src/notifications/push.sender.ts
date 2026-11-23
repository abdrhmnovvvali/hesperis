import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { type App, cert, deleteApp, initializeApp } from 'firebase-admin/app';
import { getMessaging, type Message } from 'firebase-admin/messaging';
import type { Env } from '../config/env.validation.js';
import type { NotificationContent } from './notification-content.js';

export interface PushMessage {
  token: string;
  content: NotificationContent;
}

export interface PushResult {
  sent: number;
  /** Tokens FCM no longer accepts; the caller deletes them. */
  invalidTokens: string[];
}

/** Sends notifications; swapped for a fake in tests. */
export abstract class PushSender {
  abstract readonly enabled: boolean;
  abstract send(messages: PushMessage[]): Promise<PushResult>;
}

const DEAD_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
  'messaging/invalid-argument',
]);

/**
 * Firebase Cloud Messaging (HTTP v1 via firebase-admin). Reads the service
 * account from FIREBASE_SERVICE_ACCOUNT (a path, default
 * ./firebase-service-account.json, or the JSON itself). Without one, push is
 * off and the scheduler does nothing.
 */
@Injectable()
export class FcmPushSender extends PushSender {
  private readonly logger = new Logger(FcmPushSender.name);
  private readonly app?: App;

  constructor(config: ConfigService<Env, true>) {
    super();
    const source = config.get('FIREBASE_SERVICE_ACCOUNT', { infer: true });
    const json = source.trim().startsWith('{')
      ? source
      : existsSync(resolve(source))
        ? readFileSync(resolve(source), 'utf8')
        : null;
    if (!json) {
      this.logger.warn(
        'No Firebase service account: push notifications are off',
      );
      return;
    }
    this.app = initializeApp(
      { credential: cert(JSON.parse(json) as Record<string, string>) },
      'hesperis-push',
    );
  }

  get enabled(): boolean {
    return !!this.app;
  }

  async send(messages: PushMessage[]): Promise<PushResult> {
    if (!this.app || !messages.length) return { sent: 0, invalidTokens: [] };
    const invalidTokens: string[] = [];
    let sent = 0;
    // FCM accepts at most 500 messages per batch.
    for (let i = 0; i < messages.length; i += 500) {
      const batch = messages.slice(i, i + 500);
      const res = await getMessaging(this.app).sendEach(batch.map(toFcm));
      res.responses.forEach((r, j) => {
        if (r.success) sent++;
        else if (r.error && DEAD_TOKEN_CODES.has(r.error.code))
          invalidTokens.push(batch[j].token);
        else this.logger.warn(`Push failed: ${r.error?.code ?? 'unknown'}`);
      });
    }
    return { sent, invalidTokens };
  }

  async onModuleDestroy(): Promise<void> {
    if (this.app) await deleteApp(this.app);
  }
}

function toFcm({ token, content }: PushMessage): Message {
  return {
    token,
    notification: { title: content.title, body: content.body },
    data: { type: content.type, route: content.route },
    apns: { payload: { aps: { sound: 'default' } } },
    android: {
      priority: 'high',
      notification: { channelId: 'hesperis_default' },
    },
  };
}
