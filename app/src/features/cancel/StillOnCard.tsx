import React from 'react';
import { View } from 'react-native';
import { useTranslation } from 'react-i18next';
import { Btn, Muted } from '@/shared/ui/ui';
import { Display } from '@/shared/ui/Display';
import { hapticSuccess } from '@/shared/lib/haptics';
import { colors } from '@/shared/theme';
import { confirmStillOn } from './api';

/** 24 h before the date: "Still on?". If nobody confirms, the date lapses 6 h before. */
export function StillOnCard({ proposalId, iConfirmed, otherConfirmed, onDone }: { proposalId: string; iConfirmed: boolean; otherConfirmed: boolean; onDone: () => void }) {
  const { t } = useTranslation();
  return (
    <View style={{ backgroundColor: colors.primarySoft, borderRadius: 18, padding: 14, gap: 8 }}>
      <Display style={{ fontSize: 20, lineHeight: 26 }}>{t('stillOn.title')}</Display>
      {iConfirmed ? <Muted>{t('stillOn.done')}</Muted> : (
        <>
          <Muted>{otherConfirmed ? t('stillOn.otherDone') : t('stillOn.hint')}</Muted>
          <Btn label={t('stillOn.yes')} onPress={async () => { if (await confirmStillOn(proposalId)) { hapticSuccess(); onDone(); } }} />
        </>
      )}
    </View>
  );
}
