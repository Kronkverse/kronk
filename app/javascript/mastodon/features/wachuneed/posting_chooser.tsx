import { useCallback, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import type {
  ListingLookingFor,
  ListingOffering,
} from 'mastodon/api_types/wachuneed';

import { OFFERING_LABEL, OfferingGlyph } from './offering';
import type { KindChoice } from './offering_chooser';
import { KindChooser } from './offering_chooser';
import { LOOKING_FOR_LABEL } from './wanted';

// What + opens (Tal, 2026-12-11: "the composer needs a flow to it. The
// first should be options of Buy and Sell … the categories should be the
// same if you're buying or selling"). First Buy or Sell, then the same
// kinds either way, each said for its side: Sell makes a listing on offer
// (What are you offering?, 2026-11-09), Buy a wanted ad of that kind. A
// thing is Sell's product and Buy's thing; the rest share their names.

export type PostingSide = 'sell' | 'buy';

export const POSTING_KINDS = [
  'product',
  'appointment',
  'service',
  'trip',
  'tickets',
  'lesson',
  'job',
] as const;
type PostingKind = (typeof POSTING_KINDS)[number];

// What a kind is wanted as: a thing, or the kind itself.
const lookingForOf = (kind: PostingKind): ListingLookingFor =>
  kind === 'product' ? 'thing' : kind;

const messages = defineMessages({
  label: { id: 'wachuneed.post.label', defaultMessage: 'New listing' },
  question: {
    id: 'wachuneed.post.side_question',
    defaultMessage: 'Are you buying or selling?',
  },
  sell: { id: 'wachuneed.post.sell', defaultMessage: 'Sell' },
  sellHint: {
    id: 'wachuneed.post.sell_hint',
    defaultMessage: 'Something of yours on offer: a thing, your time, a seat',
  },
  buy: { id: 'wachuneed.post.buy', defaultMessage: 'Buy' },
  buyHint: {
    id: 'wachuneed.post.buy_hint',
    defaultMessage: 'Something you are after: a wanted ad others answer',
  },
  sellQuestion: {
    id: 'wachuneed.post.sell_question',
    defaultMessage: 'What are you selling?',
  },
  buyQuestion: {
    id: 'wachuneed.post.buy_question',
    defaultMessage: 'What are you looking to buy?',
  },
  back: { id: 'wachuneed.post.back', defaultMessage: 'Back to Buy or Sell' },
});

const SideGlyph: React.FC<{ side: PostingSide }> = ({ side }) => (
  <svg
    viewBox='0 0 24 24'
    width={26}
    height={26}
    fill='none'
    stroke='currentColor'
    strokeWidth='1.6'
    strokeLinecap='round'
    strokeLinejoin='round'
    aria-hidden='true'
  >
    {side === 'sell' ? (
      <>
        <path d='M3 12l9-9h7v7l-9 9z' />
        <circle cx='15.5' cy='8.5' r='1.5' />
      </>
    ) : (
      <>
        <circle cx='11' cy='11' r='6' />
        <path d='M20 20l-4.5-4.5' />
      </>
    )}
  </svg>
);

export const PostingChooser: React.FC<{
  onOffer: (offering: ListingOffering) => void;
  onLookFor: (lookingFor: ListingLookingFor) => void;
  onCancel: () => void;
  // `?kind=wanted` (a wanted ad asked for by name) opens on Buy.
  initialSide?: PostingSide;
}> = ({ onOffer, onLookFor, onCancel, initialSide }) => {
  const intl = useIntl();
  const [side, setSide] = useState<PostingSide | null>(initialSide ?? null);

  const handleSide = useCallback((next: PostingSide) => {
    setSide(next);
  }, []);
  const handleBack = useCallback(() => {
    setSide(null);
  }, []);
  const handleKind = useCallback(
    (kind: PostingKind) => {
      if (side === 'buy') onLookFor(lookingForOf(kind));
      else onOffer(kind);
    },
    [side, onOffer, onLookFor],
  );

  const label = intl.formatMessage(messages.label);

  if (!side) {
    const sides: KindChoice<PostingSide>[] = (['sell', 'buy'] as const).map(
      (key) => ({
        key,
        name: intl.formatMessage(messages[key]),
        hint: intl.formatMessage(
          key === 'sell' ? messages.sellHint : messages.buyHint,
        ),
        glyph: <SideGlyph side={key} />,
      }),
    );
    return (
      <KindChooser
        label={label}
        question={intl.formatMessage(messages.question)}
        choices={sides}
        onPick={handleSide}
        onCancel={onCancel}
      />
    );
  }

  const kinds: KindChoice<PostingKind>[] = POSTING_KINDS.map((kind) => {
    const { label: name, hint } =
      side === 'buy'
        ? LOOKING_FOR_LABEL[lookingForOf(kind)]
        : OFFERING_LABEL[kind];
    return {
      key: kind,
      name: intl.formatMessage(name),
      hint: intl.formatMessage(hint),
      glyph: <OfferingGlyph offering={kind} size={26} />,
    };
  });

  return (
    <KindChooser
      label={label}
      question={intl.formatMessage(
        side === 'buy' ? messages.buyQuestion : messages.sellQuestion,
      )}
      choices={kinds}
      onPick={handleKind}
      onCancel={onCancel}
    >
      <button
        type='button'
        className='wachuneed-offering-change'
        onClick={handleBack}
      >
        {intl.formatMessage(messages.back)}
      </button>
    </KindChooser>
  );
};
