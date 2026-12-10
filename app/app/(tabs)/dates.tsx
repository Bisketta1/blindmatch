import React, { useCallback, useState } from 'react';
import { errorKey } from '@/shared/lib/errors';
import { RefreshControl, ScrollView, Share, Text, View } from 'react-native';
import { useFocusEffect, useRouter } from 'expo-router';
import { useTranslation } from 'react-i18next';
import { supabase } from '@/shared/api/supabase';
import { notify } from '@/shared/lib/notify';
import { Btn, H1, Muted } from '@/shared/ui/ui';
import { Display } from '@/shared/ui/Display';
import { DateCard } from '@/features/dates/DateCard';
import { FeedbackCard } from '@/features/dates/FeedbackCard';
import { formatCountdown, isPast } from '@/features/dates/countdown';
import { useNow } from '@/shared/lib/useNow';
import { addressLabel } from '@/features/dates/maps';
import { RescheduleSection } from '@/features/reschedule/RescheduleSection';
import { EmptyState } from '@/shared/ui/List';
import { VouchBox } from '@/features/vouch/VouchBox';
import { CancelSection } from '@/features/cancel/CancelSection';
import { AttendanceCard } from '@/features/cancel/AttendanceCard';
import { conflictKey, lapseUnconfirmed } from '@/features/cancel/api';
import { StillOnCard } from '@/features/cancel/StillOnCard';
import { SafetySection } from '@/features/safety/SafetySection';
import { colors } from '@/shared/theme';

type Invite = {
  invite_id: string; status: string; starts_at: string; place: string; address: string | null; description: string | null; double_date: boolean;
  other_first_name: string; clues: { prompt: string; answer: string }[]; credit: string;
  proposal_id: string; proposal_status: string; chat_open: boolean;
  needs_confirm: boolean; i_confirmed: boolean; other_confirmed: boolean;
};

export default function Dates() {
  const { t } = useTranslation();
  const router = useRouter();
  const now = useNow();
  const [rows, setRows] = useState<Invite[]>([]);
  const [refreshing, setRefreshing] = useState(false);
  const load = useCallback(async () => { await lapseUnconfirmed(); const { data, error } = await supabase.rpc('get_my_dates_v4'); if (!error) setRows((data as Invite[]) ?? []); }, []);
  useFocusEffect(useCallback(() => { load(); }, [load]));

  async function respond(id: string, accept: boolean) {
    const { data, error } = await supabase.rpc('respond_invite', { p_invite: id, p_accept: accept });
    if (error) { const k = conflictKey(error.message); notify(t('common.error'), k ? t(`dates.${k}`) : t(errorKey(error.message))); }
    else if (data === 'confirmed') notify(t('dates.confirmedTitle'), t('dates.confirmed'));
    load();
  }
  function share(r: Invite) {
    const when = new Date(r.starts_at).toLocaleString('sv-SE', { dateStyle: 'full', timeStyle: 'short' });
    const where = r.address ? addressLabel(r.address, t('dateCard.mapLinkLower')) : r.place;
    Share.share({ title: t('dateCard.shareTitle'), message: t('dateCard.shareText', { place: r.place, when, address: where, name: r.other_first_name }) });
  }

  return (
    <ScrollView style={{ backgroundColor: colors.bg }} contentContainerStyle={{ padding: 20, paddingTop: 16, paddingBottom: 32 }}
      refreshControl={<RefreshControl refreshing={refreshing} onRefresh={async () => { setRefreshing(true); await load(); setRefreshing(false); }} tintColor={colors.primary} />}>
      <H1>{t('dates.title')}</H1>
      {rows.length === 0 && <EmptyState icon="calendar" text={t('dates.empty')} />}
      {rows.map((r) => {
        const past = isPast(r.starts_at, now);
        const feedbackTime = isPast(new Date(new Date(r.starts_at).getTime() + 2 * 3600000), now);
        const cancelled = r.proposal_status === 'cancelled';
        const confirmed = r.proposal_status === 'confirmed';
        const tone = cancelled ? 'bad' : confirmed ? 'good' : r.status === 'declined' ? 'bad' : 'wait';
        const label = cancelled ? t('cancel.cancelled') : confirmed && past ? t('dates.held') : confirmed ? t('dateCard.confirmed') : r.status === 'accepted' ? t('dates.accepted') : r.status === 'declined' ? t('dates.declined') : t('dates.invite');
        return (
          <View key={r.invite_id} style={{ marginBottom: 12 }}>
            <Display style={{ fontSize: 26, lineHeight: 32 }}>{t('dates.with', { name: r.other_first_name })}</Display>
            <Muted style={{ marginTop: 2, marginBottom: 14 }}>{t('dates.credit', { names: r.credit })}</Muted>
            <DateCard place={r.place} address={r.address} description={r.description} startsAt={r.starts_at} status={{ label, tone }}
              countdown={!cancelled && (confirmed || r.status === 'accepted') ? formatCountdown(r.starts_at, now) : undefined}>
              {cancelled && <Muted>{t('cancel.cancelledNote')}</Muted>}
              {r.status === 'sent' && !past && !cancelled && (
                <View style={{ flexDirection: 'row', gap: 10 }}>
                  <Btn label={t('dates.accept')} onPress={() => respond(r.invite_id, true)} style={{ flex: 1 }} />
                  <Btn kind="soft" label={t('dates.decline')} onPress={() => respond(r.invite_id, false)} style={{ flex: 1 }} />
                </View>
              )}
              {confirmed && r.chat_open && <Btn icon="chat" label={t('dates.openChat')} onPress={() => router.push(`/date-chat/${r.proposal_id}`)} />}
              {confirmed && !past && !r.chat_open && <Muted>{t('dates.chatLater')}</Muted>}
              {confirmed && !past && r.needs_confirm && <StillOnCard proposalId={r.proposal_id} iConfirmed={r.i_confirmed} otherConfirmed={r.other_confirmed} onDone={load} />}
              {confirmed && !past && <CancelSection proposalId={r.proposal_id} onDone={load} />}
              {confirmed && !past && <RescheduleSection proposalId={r.proposal_id} startsAt={r.starts_at} onChanged={load} />}
              {confirmed && !isPast(new Date(new Date(r.starts_at).getTime() + 8 * 3600000), now) && <SafetySection proposalId={r.proposal_id} />}
              {confirmed && <Btn kind="ghost" icon="share" label={t('dateCard.share')} onPress={() => share(r)} />}
            </DateCard>
            {!past && !cancelled && <VouchBox proposalId={r.proposal_id} />}
            {r.clues.length > 0 && !past && !cancelled && (
              <View style={{ backgroundColor: colors.primarySoft, borderRadius: 20, padding: 18, marginBottom: 12, gap: 14 }}>
                <Text style={{ fontSize: 13, fontWeight: '700', letterSpacing: 1, textTransform: 'uppercase', color: colors.primary }}>{t('dates.clues')}</Text>
                {r.clues.map((c, i) => (
                  <View key={`${i}-${c.prompt}`} style={{ gap: 2, paddingTop: i ? 14 : 0, borderTopWidth: i ? 1 : 0, borderTopColor: colors.accent }}>
                    <Text style={{ fontSize: 13, color: colors.muted }}>{c.prompt}</Text>
                    <Display style={{ fontSize: 20, lineHeight: 26 }}>{c.answer}</Display>
                  </View>
                ))}
              </View>
            )}
            {confirmed && feedbackTime && <AttendanceCard proposalId={r.proposal_id} name={r.other_first_name} />}
            {confirmed && feedbackTime && <FeedbackCard proposalId={r.proposal_id} otherName={r.other_first_name} matchmakers={r.credit} />}
          </View>
        );
      })}
    </ScrollView>
  );
}
