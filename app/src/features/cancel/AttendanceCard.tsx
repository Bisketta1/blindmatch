import React, { useEffect, useState } from 'react';
import { View } from 'react-native';
import { useTranslation } from 'react-i18next';
import { Btn, Muted } from '@/shared/ui/ui';
import { Display } from '@/shared/ui/Display';
import { colors, shadow } from '@/shared/theme';
import { answerAttendance, getAttendance } from './api';

/** Private question after the date: did your date show up? Nobody else sees the answer. */
export function AttendanceCard({ proposalId }: { proposalId: string }) {
  const { t } = useTranslation();
  const [answer, setAnswer] = useState<boolean | null | undefined>(undefined);
  useEffect(() => { getAttendance(proposalId).then(setAnswer); }, [proposalId]);
  if (answer === undefined) return null;
  async function send(came: boolean) { if (await answerAttendance(proposalId, came)) setAnswer(came); }
  return (
    <View style={[{ backgroundColor: colors.card, borderRadius: 20, padding: 18, gap: 10, marginBottom: 12 }, shadow.card]}>
      <Display style={{ fontSize: 20, lineHeight: 26 }}>{t('attendance.title')}</Display>
      {answer === null ? (
        <>
          <Muted>{t('attendance.hint')}</Muted>
          <Btn label={t('attendance.yes')} onPress={() => send(true)} />
          <Btn kind="soft" label={t('attendance.no')} onPress={() => send(false)} />
        </>
      ) : <Muted>{t('attendance.thanks')}</Muted>}
    </View>
  );
}
