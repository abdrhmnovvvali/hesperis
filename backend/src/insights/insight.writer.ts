import { Injectable, Logger } from '@nestjs/common';
import { AiClient } from '../ai/ai.client.js';
import type { Language } from '../common/astro-names.js';
import {
  INSIGHT_SCHEMA,
  type InsightPrompt,
  type InsightText,
  shapeInsight,
  validateInsight,
} from './insight.writers.js';

/** Writes one analysis with the AI and checks it; one retry with feedback. */
@Injectable()
export class InsightWriter {
  private readonly logger = new Logger(InsightWriter.name);

  constructor(private readonly ai: AiClient) {}

  get enabled(): boolean {
    return this.ai.enabled;
  }

  async write(spec: InsightPrompt, language: Language): Promise<InsightText> {
    if (!this.enabled) throw new Error('AI is not configured');
    let feedback = '';
    for (let attempt = 1; attempt <= 2; attempt++) {
      const answer = await this.ai.json({
        system: spec.system,
        prompt: feedback ? `${spec.prompt}\n\n${feedback}` : spec.prompt,
        schema: INSIGHT_SCHEMA,
      });
      const problems = validateInsight(answer, language, spec);
      if (!problems.length) return shapeInsight(answer as InsightText);
      this.logger.warn(`insight attempt ${attempt}: ${problems.join('; ')}`);
      feedback = `Your previous answer was rejected: ${problems.join('; ')}. Fix these and answer again.`;
    }
    throw new Error('AI insight rejected');
  }
}
