import { useCallback, useEffect, useMemo, useState } from 'react';

import { defineMessages, useIntl, FormattedMessage } from 'react-intl';

import { Link, useHistory, useParams } from 'react-router-dom';

import EditIcon from '@/material-icons/400-24px/edit.svg?react';
import { apiOpenMateConversation } from 'mastodon/api/nudges_conversations';
import { apiGetWachuneedListing, listingPath } from 'mastodon/api/wachuneed';
import type {
  ApiListingJSON,
  ApiListingVariantsJSON,
} from 'mastodon/api_types/wachuneed';
import { AttachmentSection } from 'mastodon/components/attachment_section';
import { Avatar } from 'mastodon/components/avatar';
import { KornerShell } from 'mastodon/components/korner_shell';
import { LinkifiedText } from 'mastodon/components/linkified_text';
import { ListingPhotos } from 'mastodon/components/listing_photos';
import { useRegisterPageAction } from 'mastodon/features/ui/components/page_action_context';
import { writeComposerDraft } from 'mastodon/hooks/useComposerDraft';
import { useNamedLink } from 'mastodon/hooks/useNamedLink';
import { me } from 'mastodon/initial_state';

import { AnswerWanted } from './answer_wanted';
import { AskForListing } from './ask_for_listing';
import { LessonSection } from './lesson_section';
import { ListingBookingSummary } from './listing_booking_summary';
import {
  ListingOptionsChooser,
  chosenExtraCents,
  formatListingAmount,
} from './listing_options_chooser';
import { formatListingPrice } from './listing_price';
import {
  ListingVariantChooser,
  selectedVariant,
} from './listing_variant_chooser';
import type { ChosenVariant } from './listing_variant_chooser';
import { ListingAnswers } from './requests_view';
import { wantedFactsOf } from './wanted';

// /hub/wachuneed/listings/:id — the listing detail page. Before this
// existed the grid tiles on /hub/wachuneed rendered as inert divs
// because <SpaceCard> falls back to `as='div'` when no `to=` prop is
// passed, so tapping any listing did nothing (Tal 2026-09-20: 'the
// wachuneed space, i can't open an offering').
//
// Kept intentionally simple for now — the fetch, the four pieces of
// content (title, photos, description), poster line,
// and a "Message the poster" affordance that routes to Nudges. Making
// an offer (POST /api/v1/wachuneed/listings/:id/offers, model
// ListingOffer) needs its own composer; noted as follow-up.

const messages = defineMessages({
  loading: {
    id: 'wachuneed.detail.loading',
    defaultMessage: 'Loading listing…',
  },
  gone: {
    id: 'wachuneed.detail.gone',
    defaultMessage: "This listing isn't available.",
  },
  back: {
    id: 'wachuneed.detail.back',
    defaultMessage: 'Back to Wachuneed',
  },
  postedBy: {
    id: 'wachuneed.detail.posted_by',
    defaultMessage: 'Posted by',
  },
  messagePoster: {
    id: 'wachuneed.detail.message_poster',
    defaultMessage: 'Message the poster',
  },
  reservedNotice: {
    id: 'wachuneed.detail.reserved',
    defaultMessage: 'This listing is on hold for another Kronker.',
  },
  // A wanted ad with the people it wants (docs/spaces/wachuneed.md,
  // Answering a wanted ad).
  takenNotice: {
    id: 'wachuneed.detail.taken',
    defaultMessage: 'Someone has been chosen for this.',
  },
  closedNotice: {
    id: 'wachuneed.detail.closed',
    defaultMessage: 'This listing is closed.',
  },
  edit: {
    id: 'wachuneed.detail.edit',
    defaultMessage: 'Edit listing',
  },
  // The message a buyer's choices start, sent to the seller as written.
  enquiry: {
    id: 'wachuneed.detail.enquiry',
    defaultMessage: 'About "{title}": {choices}.',
  },
  enquiryTotal: {
    id: 'wachuneed.detail.enquiry_total',
    defaultMessage: 'About "{title}": {choices}. Total {amount}.',
  },
  quantity: { id: 'wachuneed.detail.quantity', defaultMessage: 'How many' },
  quantityIn: {
    id: 'wachuneed.detail.quantity_in',
    defaultMessage: 'Quantity: {count}',
  },
  total: { id: 'wachuneed.options.total', defaultMessage: 'Total {amount}' },
  soldOut: {
    id: 'wachuneed.availability.sold_out',
    defaultMessage: 'Sold out',
  },
  madeToOrder: {
    id: 'wachuneed.availability.made_to_order',
    defaultMessage: 'Made to order',
  },
  basedIn: { id: 'wachuneed.detail.based_in', defaultMessage: 'Based in' },
  payment: { id: 'wachuneed.detail.payment', defaultMessage: 'How to pay' },
  handover: {
    id: 'wachuneed.detail.handover',
    defaultMessage: 'Pickup and postage',
  },
  seeShop: {
    id: 'wachuneed.detail.see_shop',
    defaultMessage: 'See everything from {shop}',
  },
  wanted: { id: 'wachuneed.card.wanted', defaultMessage: 'Wanted' },
  forSale: { id: 'wachuneed.card.offered', defaultMessage: 'For sale' },
  // A wanted ad's set price is what the poster pays.
  paying: { id: 'wachuneed.detail.paying', defaultMessage: 'Paying {price}' },
});

const ListingDetailBody: React.FC<{ id: string }> = ({ id }) => {
  const intl = useIntl();
  const [listing, setListing] = useState<ApiListingJSON | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(false);
  useNamedLink(id, listing?.slug);

  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    setError(false);
    apiGetWachuneedListing(id)
      .then((data) => {
        if (cancelled) return;
        setListing(data);
        setLoading(false);
      })
      .catch(() => {
        if (cancelled) return;
        setError(true);
        setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [id]);

  // What the visitor has picked from the seller's options, by option index.
  const [chosen, setChosen] = useState<Record<number, number>>({});
  // And of what it comes in (size, colour), by axis; and how many.
  const [variantChosen, setVariantChosen] = useState<ChosenVariant>({});
  const [quantity, setQuantity] = useState(1);
  useEffect(() => {
    setChosen({});
    setVariantChosen({});
    setQuantity(1);
  }, [id]);

  const handleQuantity = useCallback<
    React.ChangeEventHandler<HTMLInputElement>
  >((e) => {
    const typed = Math.floor(Number(e.currentTarget.value));
    setQuantity(
      Number.isFinite(typed) && typed >= 1 ? Math.min(typed, 999) : 1,
    );
  }, []);

  const served = listing?.variants;
  const variants = useMemo<ApiListingVariantsJSON | null>(
    () =>
      served?.axes?.length && served.items
        ? { axes: served.axes, items: served.items }
        : null,
    [served],
  );
  const variant = selectedVariant(variants, variantChosen);
  // One of them costs: the kind picked, or the listing's own price (which
  // with kinds is the lowest of them, until one is picked).
  const unitCents = variant
    ? variant.price_cents
    : (listing?.price_cents ?? null);

  // A photo that shows a value just picked comes to the front.
  const photos = useMemo(() => {
    const all = listing?.photos ?? [];
    const picked = new Set(Object.values(variantChosen));
    const shown = all.filter(
      (photo) => photo.variant_value && picked.has(photo.variant_value),
    );
    return shown.length > 0
      ? [...shown, ...all.filter((photo) => !shown.includes(photo))]
      : all;
  }, [listing?.photos, variantChosen]);

  // Edit lives in the Ж menu (docs/design.md): the poster gets an Edit
  // listing moon. There is no inline Edit link.
  const history = useHistory();

  // "Message the poster" with something chosen: open the chat here and
  // leave the choices in its message box as a draft, for the buyer to send
  // or change. Kronk takes no order and no payment; the two of them agree
  // the rest by talking.
  const sellerId = listing?.account?.id;
  // What the chat opens with: the listing, whose "who can message you"
  // applies, and its link, which the message box shows as a card and sends
  // with the message (nudges_messenger/shared_link.ts), so the seller knows
  // what it's about (Tal, 2026-11-12: "it just opened the chat, without
  // referencing the listing").
  const chatState = useMemo(
    () =>
      listing
        ? {
            wachuneedListingId: listing.id,
            attachStatusUrl: `${window.location.origin}${listingPath(listing)}`,
            attachStatusBody: listing.title,
          }
        : undefined,
    [listing],
  );
  const handleMessageWithChoices = useCallback<
    React.MouseEventHandler<HTMLAnchorElement>
  >(
    (e) => {
      if (!listing || !sellerId) return;
      const options = listing.options ?? [];
      const picked = [
        // The kind first, in the seller's order, then any extras.
        ...(variants?.axes ?? []).flatMap((axis, index) =>
          variantChosen[index] ? [`${axis.name}: ${variantChosen[index]}`] : [],
        ),
        ...options.flatMap((option, index) => {
          const choice = option.choices[chosen[index] ?? -1];
          return choice ? [`${option.name}: ${choice.label}`] : [];
        }),
        ...(quantity > 1
          ? [intl.formatMessage(messages.quantityIn, { count: quantity })]
          : []),
      ];
      // Nothing chosen: the plain link does the job.
      if (picked.length === 0) return;

      e.preventDefault();
      const values = { title: listing.title, choices: picked.join(', ') };
      const text =
        typeof unitCents === 'number'
          ? intl.formatMessage(messages.enquiryTotal, {
              ...values,
              amount: formatListingAmount(
                (unitCents + chosenExtraCents(options, chosen)) * quantity,
                listing.price_currency,
              ),
            })
          : intl.formatMessage(messages.enquiry, values);

      const state = chatState;
      apiOpenMateConversation(sellerId, listing.id)
        .then((conversation) => {
          writeComposerDraft(`nudges:conversation:${conversation.id}`, {
            value: text,
          });
          history.push(`/nudges/${conversation.id}`, state);
          return undefined;
        })
        .catch(() => {
          history.push(`/nudges/with/${sellerId}`, state);
        });
    },
    [
      chatState,
      chosen,
      history,
      intl,
      listing,
      quantity,
      sellerId,
      unitCents,
      variantChosen,
      variants,
    ],
  );
  const handleEditFromMenu = useCallback(() => {
    history.push(`/hub/wachuneed/listings/${id}/edit`);
  }, [history, id]);
  useRegisterPageAction(
    {
      key: 'edit',
      label: intl.formatMessage(messages.edit),
      icon: EditIcon,
      iconId: 'edit',
    },
    handleEditFromMenu,
    !!me && !!listing && listing.account?.id === me,
  );

  if (loading) {
    return (
      <p className='wachuneed__status'>
        {intl.formatMessage(messages.loading)}
      </p>
    );
  }

  if (error || !listing) {
    return (
      <div className='wachuneed-detail wachuneed-detail--error'>
        <p className='wachuneed__status'>{intl.formatMessage(messages.gone)}</p>
        <Link to='/hub/wachuneed' className='wachuneed-detail__back'>
          {intl.formatMessage(messages.back)}
        </Link>
      </div>
    );
  }

  const price = formatListingPrice(intl, listing);
  const wantedFacts = wantedFactsOf(intl, listing);

  // The poster edits from the Ж menu; everyone else gets "Message the
  // poster" here.
  const isOwner = !!me && listing.account?.id === me;

  const stateNotice =
    listing.state === 'reserved'
      ? listing.kind === 'wanted'
        ? messages.takenNotice
        : messages.reservedNotice
      : listing.state === 'closed'
        ? messages.closedNotice
        : null;

  return (
    <article className='wachuneed-detail'>
      <ListingPhotos
        full
        photos={
          (listing.photos ? photos : null) ??
          (listing.photo_url
            ? [
                {
                  id: 'cover',
                  url: listing.photo_url,
                  full_url: listing.photo_full_url,
                },
              ]
            : [])
        }
      />

      <header className='wachuneed-detail__header'>
        <h1 className='wachuneed-detail__title'>{listing.title}</h1>
        <div className='wachuneed-detail__meta'>
          {/* Wanted or For sale, first, so a request never reads as
              something for sale (Tal, 2026-12-11). */}
          {listing.kind === 'wanted' ? (
            <span className='wachuneed-detail__chip wachuneed-detail__chip--wanted'>
              {intl.formatMessage(messages.wanted)}
            </span>
          ) : (
            <span className='wachuneed-detail__chip'>
              {intl.formatMessage(messages.forSale)}
            </span>
          )}
          {price ? (
            <span className='wachuneed-detail__price'>
              {listing.kind === 'wanted' &&
              (listing.price_type ?? 'fixed') === 'fixed'
                ? intl.formatMessage(messages.paying, { price })
                : price}
            </span>
          ) : null}
          {wantedFacts.map((fact) => (
            <span key={fact} className='wachuneed-detail__fact'>
              {fact}
            </span>
          ))}
          {/* Where it is shows once: as its Place's card in Konnected
              when it has one (decisions.md, 2026-10-27). */}
          {listing.location && !listing.place_id ? (
            <span className='wachuneed-detail__location'>
              {listing.location}
            </span>
          ) : null}
        </div>
      </header>

      {/* What it's Konnected to, as small squares under its title, as on a
          projekt (Tal, 2026-12-15). */}
      <AttachmentSection
        korner='wachuneed'
        recordId={listing.id}
        canManage={isOwner}
        squares
      />

      {stateNotice ? (
        <p className='wachuneed-detail__notice'>
          {intl.formatMessage(stateNotice)}
        </p>
      ) : null}

      {listing.description ? (
        <p className='wachuneed-detail__description'>
          <LinkifiedText text={listing.description} />
        </p>
      ) : null}

      {/* A lesson (docs/spaces/wachuneed.md, Lessons): locked, with
          Unlock, or the lesson itself. It asks for itself, so the Ask
          button and quantity below leave it out. */}
      {listing.offering === 'lesson' ? (
        <LessonSection
          listing={listing}
          isOwner={isOwner}
          signedIn={!!me}
          canAsk={
            !isOwner &&
            listing.state === 'live' &&
            listing.can_message !== false
          }
        />
      ) : null}

      {listing.kind !== 'wanted' &&
      listing.offering !== 'lesson' &&
      listing.booking ? (
        <ListingBookingSummary booking={listing.booking} />
      ) : null}

      {listing.kind !== 'wanted' && variants ? (
        <ListingVariantChooser
          variants={variants}
          chosen={variantChosen}
          onChoose={setVariantChosen}
        />
      ) : null}

      {listing.kind !== 'wanted' &&
      !variants &&
      listing.availability &&
      listing.availability !== 'available' ? (
        <p className='wachuneed-variants__state'>
          {intl.formatMessage(
            listing.availability === 'sold_out'
              ? messages.soldOut
              : messages.madeToOrder,
          )}
        </p>
      ) : null}

      {listing.kind !== 'wanted' && (listing.options ?? []).length > 0 ? (
        <ListingOptionsChooser
          options={listing.options ?? []}
          chosen={chosen}
          onChoose={setChosen}
          priceCents={unitCents}
          currency={listing.price_currency}
          quantity={quantity}
        />
      ) : null}

      {/* How many, for something that keeps selling or comes in kinds; and
          what that comes to when there are no extras to show a total. */}
      {listing.kind !== 'wanted' &&
      listing.offering !== 'lesson' &&
      (listing.ongoing || variants) ? (
        <div className='wachuneed-detail__buy'>
          <label className='wachuneed-detail__quantity'>
            <span>{intl.formatMessage(messages.quantity)}</span>
            <input
              type='number'
              min={1}
              max={999}
              step={1}
              className='wachuneed__compose-input'
              value={quantity}
              onChange={handleQuantity}
            />
          </label>
          {(listing.options ?? []).length === 0 &&
          typeof unitCents === 'number' &&
          (variant || quantity > 1) ? (
            <p className='wachuneed-detail__total' aria-live='polite'>
              {intl.formatMessage(messages.total, {
                amount: formatListingAmount(
                  unitCents * quantity,
                  listing.price_currency,
                ),
              })}
            </p>
          ) : null}
        </div>
      ) : null}

      {listing.kind !== 'wanted' &&
      listing.offering !== 'lesson' &&
      !isOwner &&
      !!me &&
      listing.state === 'live' &&
      listing.can_message !== false ? (
        <AskForListing
          listing={listing}
          variants={variants}
          variantChosen={variantChosen}
          chosen={chosen}
          quantity={quantity}
        />
      ) : null}

      {/* A wanted ad: anyone who can see it may answer; its poster sees
          the answers here and chooses (docs/spaces/wachuneed.md,
          Answering a wanted ad). */}
      {listing.kind === 'wanted' &&
      !isOwner &&
      !!me &&
      listing.can_message !== false ? (
        <AnswerWanted listing={listing} />
      ) : null}
      {listing.kind === 'wanted' && isOwner ? (
        <ListingAnswers listingId={listing.id} />
      ) : null}

      {listing.kind !== 'wanted' &&
      listing.shop_details &&
      (listing.shop_details.based_in ??
        listing.shop_details.payment ??
        listing.shop_details.handover) ? (
        <dl className='wachuneed-detail__terms'>
          {listing.shop_details.based_in ? (
            <>
              <dt>{intl.formatMessage(messages.basedIn)}</dt>
              <dd>{listing.shop_details.based_in}</dd>
            </>
          ) : null}
          {listing.shop_details.payment ? (
            <>
              <dt>{intl.formatMessage(messages.payment)}</dt>
              <dd>{listing.shop_details.payment}</dd>
            </>
          ) : null}
          {listing.shop_details.handover ? (
            <>
              <dt>{intl.formatMessage(messages.handover)}</dt>
              <dd>{listing.shop_details.handover}</dd>
            </>
          ) : null}
        </dl>
      ) : null}

      {listing.shop && listing.kind !== 'wanted' ? (
        <Link
          to={`/hub/wachuneed/shop/${listing.shop.acct}`}
          className='wachuneed-detail__shop'
        >
          <FormattedMessage
            {...messages.seeShop}
            values={{ shop: listing.shop.name }}
          />
        </Link>
      ) : null}

      {/* A Konnected record with something to show (a Place's map) keeps a
          card of its own; its square is under the title. */}
      <AttachmentSection
        korner='wachuneed'
        recordId={listing.id}
        cardsOnly
      />

      {listing.account ? (
        <footer className='wachuneed-detail__poster'>
          <Link
            to={`/@${listing.account.acct}`}
            className='wachuneed-detail__poster-link'
          >
            <Avatar account={listing.account} size={40} />
            <span className='wachuneed-detail__poster-name'>
              <span className='wachuneed-detail__poster-label'>
                {intl.formatMessage(messages.postedBy)}
              </span>
              <span className='wachuneed-detail__poster-acct'>
                {listing.account.display_name || `@${listing.account.acct}`}
              </span>
            </span>
          </Link>
          <div className='wachuneed-detail__actions'>
            {/* Whoever can see the listing may write about it
                (docs/spaces/wachuneed.md, Who can see it). An older server
                says nothing: offer the link as before. The listing rides
                along to Nudges. */}
            {!isOwner &&
            listing.state === 'live' &&
            listing.can_message !== false ? (
              <Link
                to={{
                  pathname: `/nudges/with/${listing.account.id}`,
                  state: chatState,
                }}
                className='wachuneed-detail__message-poster'
                onClick={handleMessageWithChoices}
              >
                <FormattedMessage {...messages.messagePoster} />
              </Link>
            ) : null}
          </div>
        </footer>
      ) : null}
    </article>
  );
};

const ListingDetail: React.FC<{ multiColumn?: boolean }> = () => {
  const { id } = useParams<{ id: string }>();
  const intl = useIntl();
  return (
    <KornerShell
      slug='wachuneed'
      label={intl.formatMessage({
        id: 'wachuneed.title',
        defaultMessage: 'Wachuneed',
      })}
      className='scrollable wachuneed wachuneed--detail'
      defaultView='detail'
      views={{
        detail: () => <ListingDetailBody id={id} />,
      }}
    />
  );
};

// eslint-disable-next-line import/no-default-export
export default ListingDetail;
