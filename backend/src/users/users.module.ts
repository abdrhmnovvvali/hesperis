import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { InsightsModule } from '../insights/insights.module.js';
import { MeController } from './me.controller.js';
import { UsersService } from './users.service.js';

@Module({
  imports: [AuthModule, InsightsModule],
  controllers: [MeController],
  providers: [UsersService],
})
export class UsersModule {}
