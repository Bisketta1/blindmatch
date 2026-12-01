import { errorKey } from './errors';

describe('errorKey', () => {
  it('maps known database errors', () => {
    expect(errorKey('new row violates row-level security policy for table "messages"')).toBe('errors.notAllowed');
    expect(errorKey('date gap conflict')).toBe('dates.errGap');
    expect(errorKey('date cap reached')).toBe('dates.errCap');
    expect(errorKey('not authenticated')).toBe('errors.signedOut');
    expect(errorKey('Network request failed')).toBe('errors.network');
  });
  it('never returns raw text for unknown errors', () => {
    expect(errorKey('duplicate key value violates unique constraint "x"')).toBe('common.error');
    expect(errorKey(undefined)).toBe('common.error');
  });
});
