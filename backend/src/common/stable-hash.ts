/** Deterministic FNV-1a 32-bit hash (same algorithm as the app's stableHash). */
export function stableHash(parts: Array<string | number>): number {
  let hash = 0x811c9dc5;
  for (const ch of parts.join('|')) {
    for (let i = 0; i < ch.length; i++) {
      hash ^= ch.charCodeAt(i);
      hash = Math.imul(hash, 0x01000193) >>> 0;
    }
  }
  return hash >>> 0;
}

/** Small seeded PRNG (mulberry32). */
export function seededRandom(seed: number): () => number {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
