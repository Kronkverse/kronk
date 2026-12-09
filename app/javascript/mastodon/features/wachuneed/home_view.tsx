import { useCallback, useEffect, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { useHistory } from 'react-router-dom';

import { apiGetAllListings } from 'mastodon/api/wachuneed';
import { apiGetWachuneedShops } from 'mastodon/api/wachuneed_shops';
import type { ApiShopJSON } from 'mastodon/api/wachuneed_shops';
import type { ApiListingJSON } from 'mastodon/api_types/wachuneed';
import { EmptyState } from 'mastodon/components/empty_state';
import { KornerPill } from 'mastodon/components/korner_pill';
import { LoadingState } from 'mastodon/components/loading_state';
import { SpaceGrid } from 'mastodon/components/space_grid';
import { me } from 'mastodon/initial_state';

import { ListingCard } from './listing_card';
import { ShopCard } from './shop_card';

// /hub/wachuneed — Wachuneed on one page, four sections down it, each a
// row that scrolls sideways (Tal, 2026-11-26, Kommons "'Filter'"):
//
//   Shops      every shop with something on offer
//   Acquire    what the community has on offer
//   Earn       what the community wants: jobs, and things to buy
//   Offerings  what you have shared with the community (your own live
//              listings, offered or wanted)
//
// A section with nothing in it is left out. Until then (2026-11-16 to
// 2026-11-26) it was the shops along the top and one grid of everything
// under them, narrowed by a Filter dropdown (`?show=offered|wanted`); before
// that, a row each of Offered, Desired and Shops, each with See all to a
// section of its own (2026-10-29). Those addresses now land here
// (index.tsx, config/routes.rb).

const messages = defineMessages({
  loading: { id: 'wachuneed.loading', defaultMessage: 'Loading listings…' },
  shops: { id: 'wachuneed.home.shops', defaultMessage: 'Shops' },
  acquire: { id: 'wachuneed.home.acquire', defaultMessage: 'Acquire' },
  earn: { id: 'wachuneed.home.earn', defaultMessage: 'Earn' },
  offerings: { id: 'wachuneed.home.offerings', defaultMessage: 'Offerings' },
  empty: { id: 'wachuneed.empty', defaultMessage: 'Nothing on offer yet' },
  emptyBody: {
    id: 'wachuneed.empty.body',
    defaultMessage:
      'Art, stuff and offerings from the community show up here. Be the first to list something.',
  },
  listSomething: {
    id: 'wachuneed.list_something',
    defaultMessage: 'List something',
  },
});

export const WachuneedHome: React.FC = () => {
  const intl = useIntl();
  const history = useHistory();

  const [listings, setListings] = useState<ApiListingJSON[] | null>(null);
  const [shops, setShops] = useState<ApiShopJSON[]>([]);

  useEffect(() => {
    let cancelled = false;

    void Promise.allSettled([apiGetAllListings(), apiGetWachuneedShops()]).then(
      ([all, open]) => {
        if (cancelled) return undefined;
        // A part that fails to load is left out; the rest still shows.
        setListings(all.status === 'fulfilled' ? all.value : []);
        setShops(open.status === 'fulfilled' ? open.value : []);
        return undefined;
      },
    );

    return () => {
      cancelled = true;
    };
  }, []);

  const handleNew = useCallback(() => {
    history.push('/hub/wachuneed/new');
  }, [history]);

  if (!listings) {
    return <LoadingState label={intl.formatMessage(messages.loading)} />;
  }

  const isMine = (listing: ApiListingJSON) => !!me && listing.account_id === me;
  const theirs = listings.filter((listing) => !isMine(listing));
  const acquire = theirs.filter((listing) => listing.kind !== 'wanted');
  const earn = theirs.filter((listing) => listing.kind === 'wanted');
  const offerings = listings.filter(isMine);

  if (shops.length === 0 && listings.length === 0) {
    return (
      <EmptyState
        title={intl.formatMessage(messages.empty)}
        body={intl.formatMessage(messages.emptyBody)}
        action={
          <KornerPill
            label={intl.formatMessage(messages.listSomething)}
            variant='primary'
            onClick={handleNew}
          />
        }
      />
    );
  }

  const row = (heading: string, items: ApiListingJSON[]) =>
    items.length > 0 && (
      <section className='wachuneed-home__row' aria-label={heading}>
        <div className='wachuneed-home__head'>
          <h2 className='korner-section-heading'>{heading}</h2>
        </div>
        <SpaceGrid layout='row'>
          {items.map((listing) => (
            <ListingCard key={listing.id} listing={listing} />
          ))}
        </SpaceGrid>
      </section>
    );

  return (
    <div className='wachuneed-home'>
      {shops.length > 0 && (
        <section
          className='wachuneed-home__row'
          aria-label={intl.formatMessage(messages.shops)}
        >
          <div className='wachuneed-home__head'>
            <h2 className='korner-section-heading'>
              {intl.formatMessage(messages.shops)}
            </h2>
          </div>
          <SpaceGrid layout='row' wide>
            {shops.map((shop) => (
              <ShopCard key={shop.id} shop={shop} />
            ))}
          </SpaceGrid>
        </section>
      )}
      {row(intl.formatMessage(messages.acquire), acquire)}
      {row(intl.formatMessage(messages.earn), earn)}
      {row(intl.formatMessage(messages.offerings), offerings)}
    </div>
  );
};
