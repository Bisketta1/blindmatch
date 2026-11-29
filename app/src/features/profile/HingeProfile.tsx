import React from 'react';
import { Dimensions, Image, Text, View } from 'react-native';
import { Display } from '@/shared/ui/Display';
import { colors, radius, shadow, type } from '@/shared/theme';

export type HingeData = { name: string; age: number; city: string | null; bio: string | null; photos: string[]; answers: { prompt: string; answer: string }[] };
const W = Dimensions.get('window').width - 40;

/** Hinge-style profile: one large photo, then prompt cards and photos taking turns. Photos are full width, never carousels. */
export function HingeProfile({ data }: { data: HingeData }) {
  const items: React.ReactNode[] = [];
  const n = Math.max(data.photos.length, data.answers.length);
  for (let i = 0; i < n; i++) {
    if (i > 0 && data.photos[i]) {
      items.push(<Image key={`p${i}`} source={{ uri: data.photos[i] }} style={{ width: W, height: W * 1.25, borderRadius: radius.card, backgroundColor: colors.primarySoft }} resizeMode="cover" />);
    }
    if (data.answers[i]) {
      const a = data.answers[i];
      items.push(
        <View key={`a${i}`} style={[{ backgroundColor: colors.card, borderRadius: radius.card, padding: 22, gap: 8 }, shadow.card]}>
          <Text style={{ ...type.footnote, color: colors.muted, fontWeight: '600', letterSpacing: 0.4 }}>{a.prompt}</Text>
          <Display style={{ fontSize: 26, lineHeight: 33 }}>{a.answer}</Display>
        </View>,
      );
    }
  }
  return (
    <View style={{ gap: 14 }}>
      {data.photos[0] ? (
        <View>
          <Image source={{ uri: data.photos[0] }} style={{ width: W, height: W * 1.3, borderRadius: radius.card, backgroundColor: colors.primarySoft }} resizeMode="cover" />
          <View style={{ position: 'absolute', left: 0, right: 0, bottom: 0, padding: 18, borderBottomLeftRadius: radius.card, borderBottomRightRadius: radius.card, backgroundColor: '#2A201Ccc' }}>
            <Text style={{ color: '#fff', fontSize: 30, fontWeight: '700' }}>{data.name}, {data.age}</Text>
            {data.city ? <Text style={{ color: '#F1E8DD', ...type.subhead }}>{data.city}</Text> : null}
          </View>
        </View>
      ) : (
        <View>
          <Display style={{ fontSize: 34, lineHeight: 41 }}>{data.name}, {data.age}</Display>
          {data.city ? <Text style={{ color: colors.muted, ...type.subhead }}>{data.city}</Text> : null}
        </View>
      )}
      {data.bio ? <Text style={{ ...type.body, color: colors.text, paddingHorizontal: 4 }}>{data.bio}</Text> : null}
      {items}
    </View>
  );
}
