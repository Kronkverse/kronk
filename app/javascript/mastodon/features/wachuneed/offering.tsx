import { defineMessages } from 'react-intl';
import type { MessageDescriptor } from 'react-intl';

import type { ListingOffering } from 'mastodon/api_types/wachuneed';

// What a listing offers, picked first (Tal, 2026-11-09; docs/spaces/
// wachuneed.md, What are you offering?). A product is the plain listing;
// the others are a listing with booking, packages or lengths set up for
// that kind of offer, by their own composer (offering_composer.tsx).

export const OFFERINGS: readonly ListingOffering[] = [
  'product',
  'appointment',
  'service',
  'trip',
  'tickets',
  'lesson',
];

// A job is on offer too (Sell → A job, 2026-12-11), on the plain listing
// composer, so it isn't one of OFFERINGS' own composers.
export const isOffering = (value: unknown): value is ListingOffering =>
  typeof value === 'string' &&
  (value === 'job' || (OFFERINGS as readonly string[]).includes(value));

export const offeringMessages = defineMessages({
  // "Something to buy" read as a wanted ad on the Sell side (Tal,
  // 2026-12-11).
  product: {
    id: 'wachuneed.offering.product',
    defaultMessage: 'Something',
  },
  productHint: {
    id: 'wachuneed.offering.product_hint',
    defaultMessage: 'A thing you make or pass on',
  },
  appointment: {
    id: 'wachuneed.offering.appointment',
    defaultMessage: 'Appointment',
  },
  appointmentHint: {
    id: 'wachuneed.offering.appointment_hint',
    defaultMessage: 'People book a time with you: consultations, sessions',
  },
  service: { id: 'wachuneed.offering.service', defaultMessage: 'Service' },
  serviceHint: {
    id: 'wachuneed.offering.service_hint',
    defaultMessage: 'Packages or a quote: production, design, repairs',
  },
  trip: { id: 'wachuneed.offering.trip', defaultMessage: 'Trip or delivery' },
  tickets: { id: 'wachuneed.offering.tickets', defaultMessage: 'Tickets' },
  ticketsHint: {
    id: 'wachuneed.offering.tickets_hint',
    defaultMessage: 'Seats at a retreat, workshop or event',
  },
  tripHint: {
    id: 'wachuneed.offering.trip_hint',
    defaultMessage: 'From one place to another, at a time',
  },
  question: {
    id: 'wachuneed.offering.question',
    defaultMessage: 'What are you offering?',
  },
  change: {
    id: 'wachuneed.offering.change',
    defaultMessage: 'Change what you are offering',
  },
  lesson: { id: 'wachuneed.offering.lesson', defaultMessage: 'A lesson' },
  job: { id: 'wachuneed.offering.job', defaultMessage: 'A job' },
  jobHint: {
    id: 'wachuneed.offering.job_hint',
    defaultMessage: 'Work you will do: gardening, design, repairs',
  },
  lessonHint: {
    id: 'wachuneed.offering.lesson_hint',
    defaultMessage:
      'A tutorial or video that teaches something, opened by you for each person',
  },
});

export const OFFERING_LABEL: Record<
  ListingOffering,
  { label: MessageDescriptor; hint: MessageDescriptor }
> = {
  product: {
    label: offeringMessages.product,
    hint: offeringMessages.productHint,
  },
  appointment: {
    label: offeringMessages.appointment,
    hint: offeringMessages.appointmentHint,
  },
  service: {
    label: offeringMessages.service,
    hint: offeringMessages.serviceHint,
  },
  trip: { label: offeringMessages.trip, hint: offeringMessages.tripHint },
  tickets: {
    label: offeringMessages.tickets,
    hint: offeringMessages.ticketsHint,
  },
  lesson: { label: offeringMessages.lesson, hint: offeringMessages.lessonHint },
  job: { label: offeringMessages.job, hint: offeringMessages.jobHint },
};

// Line glyphs for each, in the space purple (--signal).
const GLYPHS: Record<ListingOffering, React.ReactNode> = {
  job: (
    <path d='M14.5 6.5a4 4 0 0 0-5 5L4 17l3 3 5.5-5.5a4 4 0 0 0 5-5l-2.5 2.5-3-3z' />
  ),
  product: (
    <>
      <path d='M4 9h16l-1.5 10h-13z' />
      <path d='M9 9V6a3 3 0 0 1 6 0v3' />
    </>
  ),
  appointment: (
    <>
      <circle cx='12' cy='12' r='8' />
      <path d='M12 8v4l3 2' />
    </>
  ),
  service: (
    <>
      <path d='M9 18V6l10-2v12' />
      <circle cx='6.5' cy='18' r='2.5' />
      <circle cx='16.5' cy='16' r='2.5' />
    </>
  ),
  trip: (
    <>
      <circle cx='6' cy='18' r='2.5' />
      <circle cx='18' cy='6' r='2.5' />
      <path d='M8.5 18H15a3 3 0 0 0 0-6H9a3 3 0 0 1 0-6h6.5' />
    </>
  ),
  tickets: (
    <>
      <path d='M4 7h16v3a2 2 0 0 0 0 4v3H4v-3a2 2 0 0 0 0-4z' />
      <path d='M14 7v10' strokeDasharray='2 2' />
    </>
  ),
  lesson: (
    <>
      <path d='M3 9l9-4 9 4-9 4z' />
      <path d='M7 11v4c0 1.5 2.2 3 5 3s5-1.5 5-3v-4' />
      <path d='M21 9v5' />
    </>
  ),
};

export const OfferingGlyph: React.FC<{
  offering: ListingOffering;
  size?: number;
}> = ({ offering, size = 24 }) => (
  <svg
    viewBox='0 0 24 24'
    width={size}
    height={size}
    fill='none'
    stroke='currentColor'
    strokeWidth='1.6'
    strokeLinecap='round'
    strokeLinejoin='round'
    aria-hidden='true'
  >
    {GLYPHS[offering]}
  </svg>
);
