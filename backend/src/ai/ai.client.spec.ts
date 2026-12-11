import { describe, expect, it } from 'vitest';
import { strictSchema } from './ai.client.js';

describe('strictSchema', () => {
  it('closes every object and requires all its properties', () => {
    const schema = strictSchema({
      type: 'object',
      properties: {
        overview: { type: 'string' },
        cards: {
          type: 'array',
          items: {
            type: 'object',
            properties: { title: { type: 'string' }, body: { type: 'string' } },
          },
        },
        answer: { type: 'string' },
      },
      required: ['overview'],
    });
    expect(schema).toEqual({
      type: 'object',
      properties: {
        overview: { type: 'string' },
        cards: {
          type: 'array',
          items: {
            type: 'object',
            properties: { title: { type: 'string' }, body: { type: 'string' } },
            required: ['title', 'body'],
            additionalProperties: false,
          },
        },
        answer: { type: 'string' },
      },
      required: ['overview', 'cards', 'answer'],
      additionalProperties: false,
    });
  });
});
