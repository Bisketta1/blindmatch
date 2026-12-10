import React, { useEffect, useState } from 'react';
import { Text, View } from 'react-native';
import { useTranslation } from 'react-i18next';
import { Display } from '@/shared/ui/Display';
import { colors } from '@/shared/theme';
import { Vouch, getDateVouches } from './api';

/** What the matchmakers wrote about why the two fit. Shown to a single only after the invite is sent. */
export function VouchBox({ proposalId }: { proposalId: string }) {
  const { t } = useTranslation();
  const [items, setItems] = useState<Vouch[]>([]);
  useEffect(() => { getDateVouches(proposalId).then(setItems); }, [proposalId]);
  if (items.length === 0) return null;
  return (
    <View style={{ borderLeftWidth: 3, borderLeftColor: colors.gold, paddingLeft: 14, marginBottom: 12, gap: 10 }}>
      <Text style={{ fontSize: 13, fontWeight: '700', letterSpacing: 1, textTransform: 'uppercase', color: colors.goldText }}>{t('vouch.title')}</Text>
      {items.map((v, i) => (
        <View key={`${i}-${v.matchmaker_first_name}`} style={{ gap: 2 }}>
          <Display style={{ fontSize: 19, lineHeight: 26 }}>{`“${v.body}”`}</Display>
          <Text style={{ color: colors.muted, fontSize: 13 }}>{v.matchmaker_first_name}</Text>
        </View>
      ))}
    </View>
  );
}
