import { Injectable, Logger } from '@nestjs/common';
import { GeminiClient } from '../ai/gemini.client.js';
import type { Language } from '../common/astro-names.js';
import {
  INSIGHT_SCHEMA,
  type InsightPrompt,
  type InsightText,
  shapeInsight,
  validateInsight,
} from './insight.writers.js';

/** Writes one analysis with Gemini and checks it; one retry with feedback. */
@Injectable()
export class InsightWriter {
  private readonly logger = new Logger(InsightWriter.name);

  constructor(private readonly gemini: GeminiClient) {}

  get enabled(): boolean {
    return this.gemini.enabled;
  }

  async write(spec: InsightPrompt, language: Language): Promise<InsightText> {
    if (!this.enabled) throw new Error('AI is not configured');
    let feedback = '';
    for (let attempt = 1; attempt <= 2; attempt++) {
      const answer = await this.gemini.json({
        system: spec.system,
        prompt: feedback ? `${spec.prompt}\n\n${feedback}` : spec.prompt,
        schema: INSIGHT_SCHEMA,
        temperature: 0.7,
      });
      const problems = validateInsight(answer, language, spec);
      if (!problems.length) return shapeInsight(answer as InsightText);
      this.logger.warn(`insight attempt ${attempt}: ${problems.join('; ')}`);
      feedback = `Your previous answer was rejected: ${problems.join('; ')}. Fix these and answer again.`;
    }
    throw new Error('AI insight rejected');
  }
}
