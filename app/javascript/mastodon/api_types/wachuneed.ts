import type { ApiAudiencePeople } from 'mastodon/components/audience_people_panel';

// A Wachuneed listing, as served by /api/v1/wachuneed/listings and
// embedded on statuses (REST::WachuneedListingSummarySerializer).
// One photo of a listing: `url` is the small variant, `full_url` the
// original. The id is the media attachment's, which is what the edit form
// sends back as `media_attachment_ids`.
export interface ApiListingPhotoJSON {
  id: string;
  url: string;
  full_url?: string | null;
  // The choice this photo shows ("Blue"), if the seller said.
  variant_value?: string | null;
}

// Whether there is one to be had. `off` is a combination not offered at all.
export type ListingAvailability = 'available' | 'sold_out' | 'made_to_order';

// Who can message the poster about a listing (docs/spaces/wachuneed.md,
// Enquiries): the reach ladder's Mates and Orbit, or anyone on Kronk.
// Who can see it, on the reach ladder; whoever can see it can message the
// poster about it.
export type ListingVisibility = 'public' | 'mates' | 'orbit' | 'self_only';
export type ListingVariantAvailability = ListingAvailability | 'off';

// One kind of an item: a value for each axis, in axis order.
export interface ApiListingVariantItemJSON {
  values: string[];
  price_cents: number | null;
  availability: ListingVariantAvailability;
}

// What an item comes in: the choices, in the order the seller wants them
// asked, and every combination of their values.
export interface ApiListingVariantsJSON {
  axes: { name: string; values: string[] }[];
  items: ApiListingVariantItemJSON[];
}

// One option on a listing: a named group of choices ("Length": 30 minutes,
// 1 hour). `extra_cents` is what a choice adds to the listing's price.
export interface ApiListingOptionJSON {
  name: string;
  choices: { label: string; extra_cents: number }[];
}

// How a listing is booked (docs/spaces/wachuneed.md, Booking): the parts
// the seller kept, each something the person booking gives. `time`: when,
// from the seller's weekly `hours`, the `slots` they post (UTC), or with
// neither a time the person suggests. `route`: a from and a to on the Map.
// `details`: what they need, asked with `ask`. An empty object is a
// listing had by asking for it.
export type ListingBookingPart = 'time' | 'route' | 'details';
export type ListingBookingTemplate = 'appointment' | 'job' | 'request';

// One stretch of the seller's week: `day` 0 (Sunday) to 6, `from` and `to`
// as HH:MM in their `time_zone`.
export interface ApiListingHoursJSON {
  day: number;
  from: string;
  to: string;
}

export interface ApiListingBookingJSON {
  parts?: ListingBookingPart[];
  template?: ListingBookingTemplate;
  minutes?: number;
  hours?: ApiListingHoursJSON[];
  slots?: string[];
  time_zone?: string;
  ask?: string;
  // An appointment: where it happens, and how long each Length kind books.
  where?: ListingBookingWhere;
  lengths?: Record<string, number>;
}

export type ListingBookingWhere = 'online' | 'in_person' | 'either';

// What a listing offers (docs/spaces/wachuneed.md, What are you offering?).
// Null or absent is a product.
export type ListingOffering =
  | 'product'
  | 'appointment'
  | 'service'
  | 'trip'
  | 'tickets'
  | 'lesson'
  | 'job';

// One date a ticketed listing runs on (docs/spaces/wachuneed.md, Tickets).
// `seats` and `seats_left` are null when it has no limit (or is sold
// elsewhere).
export interface ApiTicketDateJSON {
  id: string;
  starts_at: string;
  ends_at: string | null;
  place: string | null;
  seats: number | null;
  seats_left: number | null;
  event_id: string | null;
  event_slug: string | null;
}

// A lesson's upload, sent only to someone who may open it.
export interface ApiLessonMediaJSON {
  id: string;
  type: 'video' | 'audio' | 'image' | 'unknown';
  url: string;
  preview_url: string | null;
  description: string | null;
}

export interface ApiLessonJSON {
  // Free or for a donation: anyone who can see the listing opens it.
  open: boolean;
  unlocked: boolean;
  has_text: boolean;
  // How many of each kind of upload it has, for the locked preview.
  counts: Partial<Record<'video' | 'audio' | 'image' | 'unknown', number>>;
  body?: string | null;
  media?: ApiLessonMediaJSON[];
}

// How the price reads (docs/spaces/wachuneed.md, Prices); null is `fixed`.
export type ListingPriceType =
  | 'fixed'
  | 'up_to'
  | 'ono'
  | 'offers'
  | 'quote'
  | 'trade'
  | 'free'
  | 'donation';
// What an amount is for; null is the whole thing.
export type ListingPriceUnit =
  | 'hour'
  | 'day'
  | 'week'
  | 'month'
  | 'session'
  | 'unit';

// What a wanted ad is after (docs/spaces/wachuneed.md, Wanted ads), and
// where the work happens.
export type ListingLookingFor =
  | 'thing'
  | 'made'
  | 'job'
  | 'help'
  | 'appointment'
  | 'service'
  | 'trip'
  | 'tickets'
  | 'lesson';
export type ListingWhereMode = 'online' | 'in_person' | 'either';

export interface ApiListingJSON {
  id: string;
  // Whose it is (the tile says Mine on your own).
  account_id?: string;
  slug?: string;
  title: string;
  description?: string | null;
  category: string;
  subcategory?: string | null;
  price_display?: string | null;
  price_type?: ListingPriceType | null;
  price_unit?: ListingPriceUnit | null;
  // Wanted ads only: what it is after, where, by when (an ISO date; for
  // `help`, the day), and how many people it wants.
  looking_for?: ListingLookingFor | null;
  where_mode?: ListingWhereMode | null;
  due_on?: string | null;
  spots?: number;
  // A wanted ad's page: how many have answered, and the viewer's answer.
  answers_count?: number;
  my_answer?: { id: string; state: string } | null;
  // Something on offer: where the viewer's own latest request stands.
  my_request?: { id: string; state: string } | null;
  // How to pay the seller, said on the listing (Lessons).
  pay_details?: string | null;
  // A lesson (docs/spaces/wachuneed.md, Lessons). `body` and `media` come
  // only when the viewer may open it.
  lesson?: ApiLessonJSON;
  location?: string | null;
  // The Place it is Konnected to, if any (detail only). Its card in
  // Konnected then says where the listing is.
  place_id?: string | null;
  state: string;
  // `offer` (on offer) or `wanted` (looking for). Older servers omit it:
  // treat absent as `offer`.
  kind?: 'offer' | 'wanted';
  // The section of the seller's shop it sits in, if any.
  shop_section_id?: string | null;
  // Where it sits in the seller's shop; null until they move things.
  shop_position?: number | null;
  // Detail endpoint only: the seller's shop when you can see it (for "See
  // everything from this shop"); who can see the listing, which is who can
  // message the poster about it; and whether you may.
  shop?: { name: string; acct: string } | null;
  visibility?: ListingVisibility;
  can_message?: boolean;
  // Detail endpoint only: what a buyer can choose.
  options?: ApiListingOptionJSON[];
  // Detail endpoint only: how it is booked, if it is.
  booking?: ApiListingBookingJSON;
  offering?: ListingOffering | null;
  // Tickets: the dates still to come, and where they are sold when not here.
  ticket_dates?: ApiTicketDateJSON[];
  ticket_url?: string | null;
  // An item that keeps selling rather than a one-off, and whether there is
  // one to be had.
  ongoing?: boolean;
  availability?: ListingAvailability;
  // Detail endpoint only: what it comes in (empty object when nothing),
  // whether it was posted to the feed, and what the seller's shop says of
  // every item.
  variants?: Partial<ApiListingVariantsJSON>;
  announced?: boolean;
  shop_details?: {
    payment?: string | null;
    handover?: string | null;
    based_in?: string | null;
  } | null;
  // First attached photo URL (small variant), null when the listing
  // has no photos. The card lays out around this — no photo, no tile.
  photo_url?: string | null;
  // Every photo in order, the cover first. Older servers omit it.
  photos?: ApiListingPhotoJSON[];
  // Detail endpoint only: the raw price (so the owner's edit form can
  // prefill it) and the full-size photo for the detail page.
  price_cents?: number | null;
  price_currency?: string | null;
  photo_full_url?: string | null;
  // Only populated on the detail endpoint
  // (GET /api/v1/wachuneed/listings/:id) — the grid + feed embed
  // omit it. Tapping a tile navigates to
  // /hub/wachuneed/listings/:id which renders <ListingDetail> with
  // the poster surfaced as "posted by @acct" + a message-poster
  // action.
  account?: {
    id: string;
    acct: string;
    display_name: string;
    avatar: string;
    avatar_static: string;
  };
  // The Krews it is for, on top of its reach, named where you may see them.
  krews?: { id: string; name: string; slug?: string }[];
  // Who it is for or kept from by name; the owner's alone (edit form).
  audience_people?: ApiAudiencePeople | null;
}
