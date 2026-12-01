import { supabase } from '@/shared/api/supabase';

export type Vouch = { matchmaker_first_name: string; body: string; mine: boolean };

export async function getDateVouches(proposalId: string): Promise<Vouch[]> {
  const { data } = await supabase.rpc('get_date_vouches', { p_proposal: proposalId });
  return (data as Vouch[]) ?? [];
}
export async function setDateVouch(proposalId: string, body: string): Promise<boolean> {
  const { error } = await supabase.rpc('set_date_vouch', { p_proposal: proposalId, p_body: body });
  return !error;
}
