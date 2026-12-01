import { looksPrivate } from './venue';

describe('looksPrivate', () => {
  it('flags homes', () => {
    expect(looksPrivate('Hemma hos mig', '')).toBe(true);
    expect(looksPrivate('Middag', 'Storgatan 12 lgh 1102, Stockholm')).toBe(true);
    expect(looksPrivate('Fika', 'Min lägenhet 3')).toBe(true);
  });
  it('lets public places through', () => {
    expect(looksPrivate('Bollhuset', 'Drottninggatan 1, Stockholm')).toBe(false);
    expect(looksPrivate('Fika', 'https://maps.app.goo.gl/abc')).toBe(false);
    expect(looksPrivate('', '')).toBe(false);
  });
});
