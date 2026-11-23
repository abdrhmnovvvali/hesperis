import { Module } from '@nestjs/common';
import { AstroModule } from '../astro/astro.module.js';
import { InsightsController } from './insights.controller.js';
import { InsightWriter } from './insight.writer.js';
import { InsightsService } from './insights.service.js';

@Module({
  imports: [AstroModule],
  controllers: [InsightsController],
  providers: [InsightsService, InsightWriter],
  exports: [InsightsService],
})
export class InsightsModule {}
