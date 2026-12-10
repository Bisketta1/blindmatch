import React, { useEffect, useState } from 'react';
import { View } from 'react-native';
import { useTranslation } from 'react-i18next';
import { Btn, Muted } from '@/shared/ui/ui';
import { Display } from '@/shared/ui/Display';
import { notify } from '@/shared/lib/notify';
import { colors, shadow } from '@/shared/theme';
import { answerAttendance, getAttendance } from './api';

/** Private question after the date: did your date show up? Nobody else sees the answer. */
export function AttendanceCard({ proposalId, name }: { proposalId: string; name: string }) {
  const { t } = useTranslation();
  const [answer, setAnswer] = useState<boolean | null | undefined>(undefined);
  const [busy, setBusy] = useState(false);
  useEffect(() => { getAttendance(proposalId).then(setAnswer); }, [proposalId]);
  if (answer === undefined) return null; // unknown (still loading or read failed): never re-ask a question that may be answered
  async function send(came: boolean) {
    if (busy) return;
    setBusy(true);
    const ok = await answerAttendance(proposalId, came);
    setBusy(false);
    if (ok) setAnswer(came); else notify(t('common.error'));
  }
  return (
    <View style={[{ backgroundColor: colors.card, borderRadius: 20, padding: 18, gap: 10, marginBottom: 12 }, shadow.card]}>
      <Display style={{ fontSize: 20, lineHeight: 26 }}>{t('attendance.title', { name })}</Display>
      {answer === null ? (
        <>
          <Muted>{t('attendance.hint')}</Muted>
          <Btn kind="soft" label={t('attendance.yes')} loading={busy} onPress={() => send(true)} />
          <Btn kind="ghost" label={t('attendance.no', { name })} disabled={busy} onPress={() => send(false)} />
        </>
      ) : <Muted>{t('attendance.thanks')}</Muted>}
    </View>
  );
}
