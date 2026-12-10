import { supabase } from '@/shared/api/supabase';

export type CancelReason = 'sjuk' | 'forhinder' | 'andrat_mig' | 'otrygg' | 'annat';
export type SlotCheck = 'ok' | 'near' | 'gap' | 'cap' | 'error';

export async function cancelDate(proposalId: string, reason: CancelReason): Promise<boolean> {
  const { error } = await supabase.rpc('cancel_date', { p_proposal: proposalId, p_reason: reason });
  return !error;
}
export async function answerAttendance(proposalId: string, came: boolean): Promise<boolean> {
  const { error } = await supabase.rpc('answer_attendance', { p_proposal: proposalId, p_came: came });
  return !error;
}
export async function getAttendance(proposalId: string): Promise<boolean | null | undefined> {
  const { data, error } = await supabase.rpc('get_my_attendance', { p_proposal: proposalId });
  return error ? undefined : (data as boolean | null);
}
/** Matchmaker pre-check for a time: 'gap' and 'cap' are blocked by the database, 'near' is only a warning. */
export async function checkDateSlot(matchId: string, startsAt: Date): Promise<SlotCheck> {
  const { data, error } = await supabase.rpc('check_date_slot', { p_match: matchId, p_starts: startsAt.toISOString() });
  return error ? 'error' : (data as SlotCheck);
}
/** Maps a database error from approving/accepting/rescheduling to a copy key, or null. */
export function conflictKey(message: string): 'errGap' | 'errCap' | null {
  if (message.includes('date gap')) return 'errGap';
  if (message.includes('date cap')) return 'errCap';
  return null;
}

export async function confirmStillOn(proposalId: string): Promise<boolean> {
  const { error } = await supabase.rpc('confirm_still_on', { p_proposal: proposalId });
  return !error;
}
/** Lazily cancels dates nobody confirmed ("still on?") that are within 6 h of start. Safe to call on every load. */
export async function lapseUnconfirmed(): Promise<void> { await supabase.rpc('lapse_unconfirmed_dates'); }
