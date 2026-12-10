/** Maps a raw database/network error message to an sv.json key, so users never see Postgres text. */
export function errorKey(message: string | undefined | null): string {
  const m = (message ?? '').toLowerCase();
  if (m.includes('invalid login')) return 'errors.wrongLogin';
  if (m.includes('already registered') || m.includes('already been registered')) return 'errors.alreadyRegistered';
  if (m.includes('password should be')) return 'errors.password';
  if (m.includes('email not confirmed')) return 'errors.emailUnconfirmed';
  if (m.includes('rate limit') || m.includes('too many')) return 'errors.tooMany';
  if (m.includes('date gap')) return 'dates.errGap';
  if (m.includes('date cap')) return 'dates.errCap';
  if (m.includes('row-level security') || m.includes('not allowed') || m.includes('permission denied')) return 'errors.notAllowed';
  if (m.includes('not authenticated') || m.includes('jwt')) return 'errors.signedOut';
  if (m.includes('network') || m.includes('failed to fetch') || m.includes('timeout')) return 'errors.network';
  return 'common.error';
}
