import { Module } from '@nestjs/common';
import { AstroController, MeAstroController } from './astro.controller.js';
import { AstroService } from './astro.service.js';

@Module({
  controllers: [AstroController, MeAstroController],
  providers: [AstroService],
  exports: [AstroService],
})
export class AstroModule {}
