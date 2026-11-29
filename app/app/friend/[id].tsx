import React, { useEffect, useState } from 'react';
import { ScrollView } from 'react-native';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { useTranslation } from 'react-i18next';
import { supabase } from '@/shared/api/supabase';
import { ageFromBirthDate } from '@/shared/lib/age';
import { Btn, Muted } from '@/shared/ui/ui';
import { HingeProfile } from '@/features/profile/HingeProfile';
import { colors } from '@/shared/theme';

type Prof = { id: string; first_name: string; birth_date: string; city: string | null; bio: string | null; photos: string[] };

export default function FriendProfile() {
  const { t } = useTranslation();
  const router = useRouter();
  const { id } = useLocalSearchParams<{ id: string }>();
  const [p, setP] = useState<Prof | null | undefined>(undefined);
  const [answers, setAnswers] = useState<{ prompt: string; answer: string }[]>([]);

  useEffect(() => {
    (async () => {
      const { data } = await supabase.from('profiles').select('id,first_name,birth_date,city,bio,photos').eq('id', id).maybeSingle();
      setP((data as Prof) ?? null);
      const { data: a } = await supabase.from('profile_answers').select('answer,position,prompts(text_sv)').eq('profile_id', id).order('position');
      setAnswers((a ?? []).map((x: any) => ({ prompt: x.prompts?.text_sv ?? '', answer: x.answer })));
    })();
  }, [id]);

  return (
    <ScrollView style={{ backgroundColor: colors.bg }} contentContainerStyle={{ padding: 18, paddingTop: 8, paddingBottom: 40 }}>
      <Btn kind="ghost" icon="back" label={t('common.back')} onPress={() => router.back()} style={{ alignSelf: 'flex-start', marginBottom: 8 }} />
      {p === null && <Muted>{t('friends.notFound')}</Muted>}
      {p && <HingeProfile data={{ name: p.first_name, age: ageFromBirthDate(p.birth_date), city: p.city, bio: p.bio, photos: p.photos, answers }} />}
    </ScrollView>
  );
}
