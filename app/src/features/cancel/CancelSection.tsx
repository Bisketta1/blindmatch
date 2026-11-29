import React, { useState } from 'react';
import { Text, View } from 'react-native';
import { useTranslation } from 'react-i18next';
import { Btn, Chip, Muted } from '@/shared/ui/ui';
import { Sheet } from '@/shared/ui/Sheet';
import { hapticSuccess } from '@/shared/lib/haptics';
import { notify } from '@/shared/lib/notify';
import { colors } from '@/shared/theme';
import { CancelReason, cancelDate } from './api';

const REASONS: CancelReason[] = ['sjuk', 'forhinder', 'andrat_mig', 'otrygg', 'annat'];

/** A single cancels their own date. The other single is told only that it is cancelled, never who or why. */
export function CancelSection({ proposalId, onDone }: { proposalId: string; onDone: () => void }) {
  const { t } = useTranslation();
  const [open, setOpen] = useState(false);
  const [reason, setReason] = useState<CancelReason | null>(null);
  const [busy, setBusy] = useState(false);

  async function confirm() {
    if (!reason) return;
    setBusy(true);
    const ok = await cancelDate(proposalId, reason);
    setBusy(false);
    if (ok) { hapticSuccess(); setOpen(false); notify(t('cancel.done')); onDone(); } else notify(t('common.error'));
  }

  return (
    <>
      <Btn kind="ghost" icon="close" label={t('cancel.button')} onPress={() => { setReason(null); setOpen(true); }} />
      <Sheet visible={open} onClose={() => setOpen(false)} title={t('cancel.title')}>
        <Muted>{t('cancel.hint')}</Muted>
        <View style={{ flexDirection: 'row', flexWrap: 'wrap', marginVertical: 14 }}>
          {REASONS.map((r) => <Chip key={r} label={t(`cancel.reason.${r}`)} active={reason === r} onPress={() => setReason(r)} />)}
        </View>
        {reason === 'otrygg' && <Text style={{ color: colors.muted, marginBottom: 10 }}>{t('cancel.unsafeNote')}</Text>}
        <Btn kind="danger" label={t('cancel.confirm')} disabled={!reason} loading={busy} onPress={confirm} />
        <Btn kind="ghost" label={t('cancel.keep')} onPress={() => setOpen(false)} />
      </Sheet>
    </>
  );
}
