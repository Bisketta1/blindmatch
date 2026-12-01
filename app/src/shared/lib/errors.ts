/** Maps a raw database/network error message to an sv.json key, so users never see Postgres text. */
export function errorKey(message: string | undefined | null): string {
  const m = (message ?? '').toLowerCase();
  if (m.includes('date gap')) return 'dates.errGap';
  if (m.includes('date cap')) return 'dates.errCap';
  if (m.includes('row-level security') || m.includes('not allowed') || m.includes('permission denied')) return 'errors.notAllowed';
  if (m.includes('not authenticated') || m.includes('jwt')) return 'errors.signedOut';
  if (m.includes('network') || m.includes('failed to fetch') || m.includes('timeout')) return 'errors.network';
  return 'common.error';
}
