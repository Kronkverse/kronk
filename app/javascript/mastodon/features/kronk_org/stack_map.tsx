// The stack map on /kronk/how-it-works: Kronk and Anthemos as one stack,
// from the phone's security chip up to the community. Tap a layer to read
// where it stands. Docs: docs/spaces/kronk.md (The stack map).

import { useCallback, useState } from 'react';

import type { MessageDescriptor } from 'react-intl';
import { defineMessages, useIntl } from 'react-intl';

import classNames from 'classnames';

const messages = defineMessages({
  title: {
    id: 'kronk_org.stack.title',
    defaultMessage: 'Where Kronk is heading',
  },
  intro: {
    id: 'kronk_org.stack.intro',
    defaultMessage:
      'Kronk and Anthemos make one stack, from your phone to your community. Your data stays with you; Kronk holds only the relationships. Not all of it is built yet: tap a layer to see where it stands.',
  },
  kronk: { id: 'kronk_org.stack.kronk', defaultMessage: 'Kronk' },
  kronkRole: {
    id: 'kronk_org.stack.kronk_role',
    defaultMessage: 'Us: the relationships',
  },
  anthemos: { id: 'kronk_org.stack.anthemos', defaultMessage: 'Anthemos' },
  anthemosRole: {
    id: 'kronk_org.stack.anthemos_role',
    defaultMessage: 'You: the self',
  },

  communityName: {
    id: 'kronk_org.stack.community.name',
    defaultMessage: 'Community',
  },
  communitySummary: {
    id: 'kronk_org.stack.community.summary',
    defaultMessage: 'Krews, events and places where members meet in person.',
  },
  communityDetail: {
    id: 'kronk_org.stack.community.detail',
    defaultMessage:
      'Kronk is for people who know each other. Krews, Kalendar events and the Map help members meet, organise and look after each other offline too.',
  },

  kommonsName: {
    id: 'kronk_org.stack.kommons.name',
    defaultMessage: 'Kommons: deciding together',
  },
  kommonsSummary: {
    id: 'kronk_org.stack.kommons.summary',
    defaultMessage:
      'Petitions become motions; VO₭S settles them, one signed vote per verified person.',
  },
  kommonsDetail: {
    id: 'kronk_org.stack.kommons.detail',
    defaultMessage:
      'Today anyone can propose a change to Kronk and back it with Koin. Coming: petitions with five fields become motions, and motions are settled by VO₭S, one public, signed vote per verified person.',
  },

  spacesName: {
    id: 'kronk_org.stack.spaces.name',
    defaultMessage: 'Spaces: sharing',
  },
  spacesSummary: {
    id: 'kronk_org.stack.spaces.summary',
    defaultMessage:
      'Feed, Map, Huddle and the other korners where members share.',
  },
  spacesDetail: {
    id: 'kronk_org.stack.spaces.detail',
    defaultMessage:
      'Each korner is a space with one purpose: posts, places, calls, events, a marketplace, questions. Your Mates and Krews decide who sees what.',
  },

  graphName: {
    id: 'kronk_org.stack.graph.name',
    defaultMessage: 'The trust graph',
  },
  graphSummary: {
    id: 'kronk_org.stack.graph.summary',
    defaultMessage:
      'Invites, in-person verification and Mates: who knows whom.',
  },
  graphDetail: {
    id: 'kronk_org.stack.graph.detail',
    defaultMessage:
      'Today you join by invite, and every connection is a Mate that both people agree to. Coming: members verify each other in person, then that proof moves into credentials they hold themselves. No central authority verifies anyone.',
  },

  membraneName: {
    id: 'kronk_org.stack.membrane.name',
    defaultMessage: 'The membrane: consent',
  },
  membraneSummary: {
    id: 'kronk_org.stack.membrane.summary',
    defaultMessage:
      'Signed grants you can withdraw. The only way anything leaves you.',
  },
  membraneDetail: {
    id: 'kronk_org.stack.membrane.detail',
    defaultMessage:
      'Anthemos shares only what you agree to, signed by your phone, and Kronk shows it only while the grant stands. Today: live location on the Map. Coming: profiles, posts and votes, until every post and vote comes from your own pod.',
  },

  podName: { id: 'kronk_org.stack.pod.name', defaultMessage: 'Your pod' },
  podSummary: {
    id: 'kronk_org.stack.pod.summary',
    defaultMessage:
      'Your records, history and credentials, on your own server.',
  },
  podDetail: {
    id: 'kronk_org.stack.pod.detail',
    defaultMessage:
      'Everything is sealed on your phone before it is stored, so the server holds it without reading it. Members can make a pod by signing in with Kronk.',
  },

  phoneName: {
    id: 'kronk_org.stack.phone.name',
    defaultMessage: 'Anthemos on the phone',
  },
  phoneSummary: {
    id: 'kronk_org.stack.phone.summary',
    defaultMessage:
      'Speak to record or act; every entry is signed with your key.',
  },
  phoneDetail: {
    id: 'kronk_org.stack.phone.detail',
    defaultMessage:
      'Say what you ate, where you went or how you slept, or ask it to call someone. It runs on the phone, and nothing leaves without your consent.',
  },

  osName: {
    id: 'kronk_org.stack.os.name',
    defaultMessage: 'GrapheneOS and the security chip',
  },
  osSummary: {
    id: 'kronk_org.stack.os.summary',
    defaultMessage:
      'A hardened phone; your key is made in the chip and never leaves it.',
  },
  osDetail: {
    id: 'kronk_org.stack.os.detail',
    defaultMessage:
      "Anthemos runs on GrapheneOS, a hardened Android without Google. Your key lives in the phone's security chip. Coming: Anthemos becomes part of the phone's own services.",
  },
});

interface Layer {
  key: string;
  name: MessageDescriptor;
  summary: MessageDescriptor;
  detail: MessageDescriptor;
}

// Top to bottom, as drawn.
const KRONK_LAYERS: Layer[] = [
  {
    key: 'community',
    name: messages.communityName,
    summary: messages.communitySummary,
    detail: messages.communityDetail,
  },
  {
    key: 'kommons',
    name: messages.kommonsName,
    summary: messages.kommonsSummary,
    detail: messages.kommonsDetail,
  },
  {
    key: 'spaces',
    name: messages.spacesName,
    summary: messages.spacesSummary,
    detail: messages.spacesDetail,
  },
  {
    key: 'graph',
    name: messages.graphName,
    summary: messages.graphSummary,
    detail: messages.graphDetail,
  },
];

const ANTHEMOS_LAYERS: Layer[] = [
  {
    key: 'membrane',
    name: messages.membraneName,
    summary: messages.membraneSummary,
    detail: messages.membraneDetail,
  },
  {
    key: 'pod',
    name: messages.podName,
    summary: messages.podSummary,
    detail: messages.podDetail,
  },
  {
    key: 'phone',
    name: messages.phoneName,
    summary: messages.phoneSummary,
    detail: messages.phoneDetail,
  },
  {
    key: 'os',
    name: messages.osName,
    summary: messages.osSummary,
    detail: messages.osDetail,
  },
];

export const StackMap: React.FC = () => {
  const intl = useIntl();
  const [open, setOpen] = useState<string | null>(null);

  const handleToggle = useCallback((e: React.MouseEvent<HTMLButtonElement>) => {
    const key = e.currentTarget.dataset.layer ?? null;
    setOpen((current) => (current === key ? null : key));
  }, []);

  const group = (
    side: 'kronk' | 'anthemos',
    label: MessageDescriptor,
    role: MessageDescriptor,
    layers: Layer[],
  ) => (
    <div className={`kronk-stack__group kronk-stack__group--${side}`}>
      <div className='kronk-stack__side'>
        <strong>{intl.formatMessage(label)}</strong>
        <span>{intl.formatMessage(role)}</span>
      </div>
      <ol className='kronk-stack__layers'>
        {layers.map((layer) => {
          const isOpen = open === layer.key;
          const detailId = `kronk-stack-${layer.key}`;
          return (
            <li
              key={layer.key}
              className={classNames('kronk-stack__layer', {
                'kronk-stack__layer--membrane': layer.key === 'membrane',
                'kronk-stack__layer--open': isOpen,
              })}
            >
              <button
                type='button'
                aria-expanded={isOpen}
                aria-controls={detailId}
                data-layer={layer.key}
                onClick={handleToggle}
              >
                <span className='kronk-stack__name'>
                  {intl.formatMessage(layer.name)}
                </span>
                <span className='kronk-stack__summary'>
                  {intl.formatMessage(layer.summary)}
                </span>
              </button>
              <p id={detailId} className='kronk-stack__detail' hidden={!isOpen}>
                {intl.formatMessage(layer.detail)}
              </p>
            </li>
          );
        })}
      </ol>
    </div>
  );

  return (
    <section className='kronk-stack' aria-labelledby='kronk-stack-title'>
      <h2 id='kronk-stack-title'>{intl.formatMessage(messages.title)}</h2>
      <p>{intl.formatMessage(messages.intro)}</p>
      {group('kronk', messages.kronk, messages.kronkRole, KRONK_LAYERS)}
      {group(
        'anthemos',
        messages.anthemos,
        messages.anthemosRole,
        ANTHEMOS_LAYERS,
      )}
    </section>
  );
};
