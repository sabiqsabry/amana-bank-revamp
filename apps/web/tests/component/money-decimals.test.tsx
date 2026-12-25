// "LKR 22,000 .00": a wrapper such as `.legend span { gap: … }` out-ranks a lone class and used to push the decimals away from the whole part.
// jsdom has no layout, so this guards (1) the markup (whole and decimals adjacent, no whitespace between) and
// (2) that the stylesheet re-asserts gap:0 on the inner parts at a specificity no single wrapper class can beat.
import { render } from '@testing-library/react';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { describe, expect, it } from 'vitest';
import { Money } from '../../src/design';

const css = readFileSync(resolve(process.cwd(), 'src/design/Money.module.css'), 'utf8');

describe('Money decimals stay attached to the whole part', () => {
  it('renders whole and decimals as adjacent siblings with no text between them', () => {
    const { container } = render(<span><Money minor={2200000} size="small" alwaysShow /></span>);
    const num = container.querySelector('[class*="num"]')!;
    expect(num.childNodes).toHaveLength(2);
    expect(num.textContent).toBe('22,000.00');
    expect(num.children[0]!.textContent).toBe('22,000');
    expect(num.children[1]!.textContent).toBe('.00');
  });
  it('keeps the same markup inside a legend-like wrapper', () => {
    const { container } = render(<div className="legend"><span>You own <b><Money minor={2200000} size="small" alwaysShow /></b></span></div>);
    expect(container.querySelector('[class*="num"]')!.textContent).toBe('22,000.00');
  });
  it('stylesheet resets the gap on .num at higher specificity than `.wrapper span`', () => {
    expect(css).toMatch(/\.money \.num\s*\{[^}]*gap:\s*0\b/);
    expect(css).toMatch(/\.money \.visual\s*\{[^}]*gap:\s*0\.28em/);
  });
});
