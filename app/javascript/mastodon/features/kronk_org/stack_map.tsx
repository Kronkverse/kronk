// The map on /kronk/how-it-works: Kronk in the middle with its spaces
// around it, and members arriving from their own pods, each through a
// shield they control. Members also link to each other directly, around
// Kronk rather than through it. The same picture, seen from the member's
// side, is on how.anthemos.org. Docs: docs/spaces/kronk.md (The map).

import { defineMessages, useIntl } from 'react-intl';

import AustraliaIcon from '@/material-icons/400-24px/australia.svg?react';
import ConstructionIcon from '@/material-icons/400-24px/construction.svg?react';
import HeadphonesIcon from '@/material-icons/400-24px/headphones.svg?react';
import HomeIcon from '@/material-icons/400-24px/home.svg?react';

const messages = defineMessages({
  title: {
    id: 'kronk_org.stack.title',
    defaultMessage: 'How it fits together',
  },
  intro: {
    id: 'kronk_org.stack.intro',
    defaultMessage:
      'Kronk sits in the middle, with its spaces around it. Members come to it from their own pods, each through a shield they control, and they can also link to each other directly, without Kronk in between. Not all of this is built yet.',
  },
  aria: {
    id: 'kronk_org.stack.aria',
    defaultMessage:
      "Kronk in the middle with Kommons, Booth, Map and Feed around it; four members, each with a pod and a shield, linked into Kronk's spaces and to each other directly",
  },
  member: { id: 'kronk_org.stack.member', defaultMessage: 'a member' },
  kommons: { id: 'kronk_org.stack.kommons', defaultMessage: 'Kommons' },
  kommonsSub: {
    id: 'kronk_org.stack.kommons_sub',
    defaultMessage: 'petitions, votes',
  },
  booth: { id: 'kronk_org.stack.booth', defaultMessage: 'Booth' },
  boothSub: { id: 'kronk_org.stack.booth_sub', defaultMessage: 'audio rooms' },
  map: { id: 'kronk_org.stack.map', defaultMessage: 'Map' },
  mapSub: { id: 'kronk_org.stack.map_sub', defaultMessage: 'locations' },
  feed: { id: 'kronk_org.stack.feed', defaultMessage: 'Feed' },
  feedSub: { id: 'kronk_org.stack.feed_sub', defaultMessage: 'posts' },
  keyKronk: {
    id: 'kronk_org.stack.key_kronk',
    defaultMessage: "into Kronk's spaces",
  },
  keyDirect: {
    id: 'kronk_org.stack.key_direct',
    defaultMessage: 'member to member, direct',
  },
  keyShield: {
    id: 'kronk_org.stack.key_shield',
    defaultMessage: "each member's shield",
  },
});

const POD = 'M18 46h36a12 12 0 0 0 1-23.9A17 17 0 0 0 23 18 14 14 0 0 0 18 46z';

// Kronk at the centre, its spaces on the diagonals, members on the edges.
const C = 240;
const SPACES = {
  kommons: { x: 169, y: 169 },
  booth: { x: 311, y: 169 },
  map: { x: 169, y: 311 },
  feed: { x: 311, y: 311 },
};
type SpaceKey = keyof typeof SPACES;

// Each member: their pod, the gate in their shield, and the two spaces
// their links run to.
const MEMBERS: {
  key: string;
  pod: [number, number];
  gate: [number, number];
  to: SpaceKey[];
}[] = [
  { key: 'top', pod: [240, 34], gate: [240, 72], to: ['kommons', 'booth'] },
  { key: 'right', pod: [446, 240], gate: [408, 240], to: ['booth', 'feed'] },
  { key: 'bottom', pod: [240, 446], gate: [240, 408], to: ['map', 'feed'] },
  { key: 'left', pod: [34, 240], gate: [72, 240], to: ['kommons', 'map'] },
];

export const StackMap: React.FC = () => {
  const intl = useIntl();

  const space = (
    key: SpaceKey,
    Icon: React.FC<React.SVGProps<SVGSVGElement>>,
    name: MessageLike,
    sub: MessageLike,
    side: 'start' | 'end',
  ) => {
    const { x, y } = SPACES[key];
    const tx = side === 'end' ? x - 28 : x + 28;
    return (
      <g>
        <circle className='kronk-stack__space' cx={x} cy={y} r={20} />
        <Icon
          className='kronk-stack__icon'
          x={x - 11}
          y={y - 11}
          width={22}
          height={22}
        />
        <text className='kronk-stack__name' x={tx} y={y - 2} textAnchor={side}>
          {intl.formatMessage(name)}
        </text>
        <text className='kronk-stack__sub' x={tx} y={y + 16} textAnchor={side}>
          {intl.formatMessage(sub)}
        </text>
      </g>
    );
  };

  return (
    <section className='kronk-stack' aria-labelledby='kronk-stack-title'>
      <h2 id='kronk-stack-title'>{intl.formatMessage(messages.title)}</h2>
      <p>{intl.formatMessage(messages.intro)}</p>

      <figure className='kronk-stack__figure'>
        <svg
          viewBox='0 0 480 480'
          role='img'
          aria-label={intl.formatMessage(messages.aria)}
        >
          {/* member to member, around Kronk rather than through it */}
          <path
            className='kronk-stack__direct'
            d='M240 34 A206 206 0 0 1 446 240 A206 206 0 0 1 240 446 A206 206 0 0 1 34 240 A206 206 0 0 1 240 34'
          />

          {MEMBERS.map((m) => (
            <g key={m.key}>
              <line
                className='kronk-stack__own'
                x1={m.pod[0]}
                y1={m.pod[1]}
                x2={m.gate[0]}
                y2={m.gate[1]}
              />
              {m.to.map((t) => (
                <line
                  key={t}
                  className='kronk-stack__link'
                  x1={m.gate[0]}
                  y1={m.gate[1]}
                  x2={SPACES[t].x}
                  y2={SPACES[t].y}
                />
              ))}
            </g>
          ))}

          {/* Kronk, and the ring its spaces sit on */}
          <circle className='kronk-stack__orbit' cx={C} cy={C} r={100} />
          <circle className='kronk-stack__core' cx={C} cy={C} r={42} />
          <text
            className='kronk-stack__glyph'
            x={C}
            y={C + 14}
            textAnchor='middle'
          >
            Ж
          </text>

          {space(
            'kommons',
            ConstructionIcon,
            messages.kommons,
            messages.kommonsSub,
            'end',
          )}
          {space(
            'booth',
            HeadphonesIcon,
            messages.booth,
            messages.boothSub,
            'start',
          )}
          {space('map', AustraliaIcon, messages.map, messages.mapSub, 'end')}
          {space('feed', HomeIcon, messages.feed, messages.feedSub, 'start')}

          {/* members: a pod, and a shield between it and Kronk */}
          {MEMBERS.map((m) => {
            const across = m.key === 'top' || m.key === 'bottom';
            return (
              <g key={m.key}>
                <rect
                  className='kronk-stack__shield'
                  x={across ? m.gate[0] - 36 : m.gate[0] - 4}
                  y={across ? m.gate[1] - 4 : m.gate[1] - 36}
                  width={across ? 72 : 8}
                  height={across ? 8 : 72}
                  rx={4}
                />
                <circle
                  className='kronk-stack__gate'
                  cx={m.gate[0]}
                  cy={m.gate[1]}
                  r={4}
                />
                <svg
                  x={m.pod[0] - 22}
                  y={m.pod[1] - 17}
                  width={44}
                  height={34}
                  viewBox='0 0 72 56'
                >
                  <path className='kronk-stack__pod' d={POD} />
                </svg>
                <text
                  className='kronk-stack__sub'
                  x={across ? m.pod[0] + 30 : m.pod[0]}
                  y={across ? m.pod[1] + 5 : m.pod[1] + 34}
                  textAnchor={across ? 'start' : 'middle'}
                >
                  {intl.formatMessage(messages.member)}
                </text>
              </g>
            );
          })}
        </svg>

        <figcaption className='kronk-stack__key'>
          <span>
            <i className='kronk-stack__key-kronk' />
            {intl.formatMessage(messages.keyKronk)}
          </span>
          <span>
            <i className='kronk-stack__key-direct' />
            {intl.formatMessage(messages.keyDirect)}
          </span>
          <span>
            <i className='kronk-stack__key-shield' />
            {intl.formatMessage(messages.keyShield)}
          </span>
        </figcaption>
      </figure>
    </section>
  );
};

type MessageLike = (typeof messages)[keyof typeof messages];
