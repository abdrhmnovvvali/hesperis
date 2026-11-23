import { Module } from '@nestjs/common';
import { AstroModule } from '../astro/astro.module.js';
import { HoroscopesModule } from '../horoscopes/horoscopes.module.js';
import { NotificationScheduler } from './notification.scheduler.js';
import { NotificationsController } from './notifications.controller.js';
import { NotificationsService } from './notifications.service.js';
import { FcmPushSender, PushSender } from './push.sender.js';

@Module({
  imports: [AstroModule, HoroscopesModule],
  controllers: [NotificationsController],
  providers: [
    NotificationsService,
    NotificationScheduler,
    { provide: PushSender, useClass: FcmPushSender },
  ],
})
export class NotificationsModule {}
