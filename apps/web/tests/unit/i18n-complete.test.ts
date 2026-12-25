// Fails when Sinhala or Tamil lack a key that English has, when a translation drops or invents a {placeholder}, or when a
// "translation" is just the English sentence. Run alone with `npm run i18n:check` to see the list.
import { describe, expect, it } from 'vitest';
import { en } from '../../src/i18n/en';
import { si } from '../../src/i18n/si';
import { ta } from '../../src/i18n/ta';

const E = en as Record<string, string>;
const placeholders = (s: string) => (s.match(/\{\w+\}/g) ?? []).sort().join(',');
const asciiWords = (s: string) => (s.replace(/\{\w+\}/g, '').match(/[A-Za-z]{3,}/g) ?? []).length;

describe.each([['Sinhala', si], ['Tamil', ta]] as const)('%s dictionary', (name, dict) => {
  const D = dict as Record<string, string | undefined>;
  it('has every key that English has', () => {
    const missing = Object.keys(E).filter((k) => !(k in D));
    expect(missing, `${name} is missing ${missing.length} keys:\n${missing.join('\n')}`).toEqual([]);
  });
  it('has no keys English does not know', () => {
    expect(Object.keys(D).filter((k) => !(k in E))).toEqual([]);
  });
  it('keeps exactly the same {placeholders} as English', () => {
    const bad = Object.keys(E).filter((k) => D[k] != null && placeholders(D[k]!) !== placeholders(E[k]!));
    expect(bad).toEqual([]);
  });
  it('does not leave English sentences in place of a translation', () => {
    const same = Object.keys(E).filter((k) => D[k] === E[k] && asciiWords(E[k]!) >= 4);
    expect(same, `${name} still shows English for:\n${same.join('\n')}`).toEqual([]);
  });
});
