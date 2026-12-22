import { defineMessages } from 'react-intl';
import type { MessageDescriptor } from 'react-intl';

// What each notification says. Keyed by `<source korner>.<verb>`, the same
// pair Nudges::EventRouter writes. Every sentence takes `{who}` (the actor,
// or "Ana and 2 others" for a rolled-up row) and reads as a plain sentence
// about the viewer's own thing.
//
// Declared statically, one descriptor per sentence, so the extractor sees
// them all — never build an id from the verb at runtime. A pair with no
// entry falls back to `generic`, which names the korner.
const sentences = defineMessages({
  feedFrothed: {
    id: 'nudges.notification.feed.frothed',
    defaultMessage: '{who} frothed your post',
  },
  feedReplied: {
    id: 'nudges.notification.feed.replied',
    defaultMessage: '{who} replied to your post',
  },
  feedMentioned: {
    id: 'nudges.notification.feed.mentioned',
    defaultMessage: '{who} mentioned you',
  },
  kommonsBacked: {
    id: 'nudges.notification.kommons.backed',
    defaultMessage: '{who} backed your proposal',
  },
  kommonsClaimed: {
    id: 'nudges.notification.kommons.claimed',
    defaultMessage: '{who} picked up your proposal',
  },
  kommonsJoined: {
    id: 'nudges.notification.kommons.joined',
    defaultMessage: '{who} joined you on a proposal',
  },
  kommonsFrothed: {
    id: 'nudges.notification.kommons.frothed',
    defaultMessage: '{who} frothed your proposal',
  },
  kommonsCommented: {
    id: 'nudges.notification.kommons.commented',
    defaultMessage: '{who} commented on your proposal',
  },
  kalendarGoing: {
    id: 'nudges.notification.kalendar.going',
    defaultMessage: '{who} is going to your event',
  },
  kalendarInterested: {
    id: 'nudges.notification.kalendar.interested',
    defaultMessage: '{who} is interested in your event',
  },
  kalendarNotGoing: {
    id: 'nudges.notification.kalendar.not_going',
    defaultMessage: "{who} can't make your event",
  },
  wachuneedOffered: {
    id: 'nudges.notification.wachuneed.offered',
    defaultMessage: '{who} asked for your listing',
  },
  wachuneedOfferAccepted: {
    id: 'nudges.notification.wachuneed.offer_accepted',
    defaultMessage: '{who} accepted your request',
  },
  wachuneedOfferDeclined: {
    id: 'nudges.notification.wachuneed.offer_declined',
    defaultMessage: '{who} declined your request',
  },
  wachuneedOfferCancelled: {
    id: 'nudges.notification.wachuneed.offer_cancelled',
    defaultMessage: '{who} called off a booking',
  },
  wachuneedPitched: {
    id: 'nudges.notification.wachuneed.pitched',
    defaultMessage: '{who} answered your wanted ad',
  },
  wachuneedPitchChosen: {
    id: 'nudges.notification.wachuneed.pitch_chosen',
    defaultMessage: '{who} chose you for their wanted ad',
  },
  wachuneedPitchDelivered: {
    id: 'nudges.notification.wachuneed.pitch_delivered',
    defaultMessage: '{who} delivered your wanted ad',
  },
  wachuneedPitchDone: {
    id: 'nudges.notification.wachuneed.pitch_done',
    defaultMessage: '{who} marked your work done',
  },
  wachuneedPitchPassed: {
    id: 'nudges.notification.wachuneed.pitch_passed',
    defaultMessage: "{who} didn't choose your answer",
  },
  wachuneedBrandListed: {
    id: 'nudges.notification.wachuneed.brand_listed',
    defaultMessage: '{who} backed your brand, and it is in Brands now',
  },
  freethedreamInvited: {
    id: 'nudges.notification.freethedream.invited',
    defaultMessage: '{who} invited you to have a look at a projekt',
  },
  freethedreamMentioned: {
    id: 'nudges.notification.freethedream.mentioned',
    defaultMessage: '{who} tagged you in a projekt’s talk',
  },
  kuestionsAnswered: {
    id: 'nudges.notification.kuestions.answered',
    defaultMessage: '{who} answered your question',
  },
  kuestionsFrothed: {
    id: 'nudges.notification.kuestions.frothed',
    defaultMessage: '{who} frothed your question',
  },
  boothFrothed: {
    id: 'nudges.notification.booth.frothed',
    defaultMessage: '{who} frothed your set',
  },
  profilePostedOn: {
    id: 'nudges.notification.profile.posted_on',
    defaultMessage: '{who} posted on your profile',
  },
  albuttsTagged: {
    id: 'nudges.notification.albutts.tagged',
    defaultMessage: '{who} tagged you in an album',
  },
  // `times` is how many photos in one photo drop (Albutts::TagNudges).
  albuttsTaggedPhoto: {
    id: 'nudges.notification.albutts.tagged_photo',
    defaultMessage:
      '{who} tagged you in {times, plural, one {a photo} other {# photos}}',
  },
  spaceInvited: {
    id: 'nudges.notification.space.invited',
    defaultMessage: '{who} invited you to take a look',
  },
  albuttsAddedPhoto: {
    id: 'nudges.notification.albutts.added_photo',
    defaultMessage: '{who} added to an album you share',
  },
  matesRequested: {
    id: 'nudges.notification.mates.requested',
    defaultMessage: '{who} reckons you should be Mates',
  },
  matesAccepted: {
    id: 'nudges.notification.mates.accepted',
    defaultMessage: '{who} is now your Mate',
  },
  boothTagged: {
    id: 'nudges.notification.booth.tagged',
    defaultMessage: '{who} credited you as an artist on a set',
  },
  boothShouted: {
    id: 'nudges.notification.booth.shouted',
    defaultMessage: '{who} gave your set a shoutout',
  },
  boothSampleAsked: {
    id: 'nudges.notification.booth.sample_asked',
    defaultMessage: '{who} asked to use your sample',
  },
  boothSampleGranted: {
    id: 'nudges.notification.booth.sample_granted',
    defaultMessage: '{who} said yes: you can use their sample',
  },
  boothSampleDeclined: {
    id: 'nudges.notification.booth.sample_declined',
    defaultMessage: '{who} said no to using their sample',
  },
  boothSampleUsed: {
    id: 'nudges.notification.booth.sample_used',
    defaultMessage: '{who} used your sample in a set',
  },
  boothWentLive: {
    id: 'nudges.notification.booth.went_live',
    defaultMessage: '{who} is live in the Booth now',
  },
  // To the host, about their own set: nobody else did anything.
  boothSetReady: {
    id: 'nudges.notification.booth.set_ready',
    defaultMessage: 'Your live set is ready to publish',
  },
  mapChallenged: {
    id: 'nudges.notification.map.challenged',
    defaultMessage: '{who} thinks your pin on the Map is out of date',
  },
  mapKustodianInvited: {
    id: 'nudges.notification.map.kustodian_invited',
    defaultMessage: '{who} asked you to look after a place with them',
  },
  mapLiveShared: {
    id: 'nudges.notification.map.live_shared',
    defaultMessage: '{who} is sharing their live location with you',
  },
  roseReceived: {
    id: 'nudges.notification.rose.received',
    defaultMessage: '{who} sent you a rose',
  },
  // No one in it: a head-count, not something a person did (Fomo noto).
  huddleGathering: {
    id: 'nudges.notification.huddle.gathering',
    defaultMessage: 'People are huddling',
  },
  // The same for a Kuddle you follow; the line under it names the Kuddle.
  huddleKuddleGathering: {
    id: 'nudges.notification.huddle.kuddle_gathering',
    defaultMessage: 'People are in a Kuddle you’re tuned in to',
  },
  freethedreamGangTalked: {
    id: 'nudges.notification.freethedream.gang_talked',
    defaultMessage: '{who} said something in a Komponent you joined',
  },
  freethedreamGangUpdated: {
    id: 'nudges.notification.freethedream.gang_updated',
    defaultMessage: '{who} added to a Komponent you joined',
  },
  freethedreamGangInvited: {
    id: 'nudges.notification.freethedream.gang_invited',
    defaultMessage: '{who} asked you into a Komponent',
  },
  freethedreamProjektBegun: {
    id: 'nudges.notification.freethedream.projekt_begun',
    defaultMessage: 'A projekt you’re in has begun',
  },
  freethedreamMyceliumMatched: {
    id: 'nudges.notification.freethedream.mycelium_matched',
    defaultMessage: '{who} needs something you shared from your Mycelium',
  },
  freethedreamItemSuggested: {
    id: 'nudges.notification.freethedream.item_suggested',
    defaultMessage: '{who} tagged you in something on a checklist',
  },
  krewJoinRequested: {
    id: 'nudges.notification.krew.join_requested',
    defaultMessage: '{who} asked to join your Krew',
  },
  krewJoinAccepted: {
    id: 'nudges.notification.krew.join_accepted',
    defaultMessage: '{who} let you into their Krew',
  },
  albuttsContributionRequested: {
    id: 'nudges.notification.albutts.contribution_requested',
    defaultMessage: '{who} asked to add photos to your album',
  },
  albuttsContributionGranted: {
    id: 'nudges.notification.albutts.contribution_granted',
    defaultMessage: '{who} let you add photos to their album',
  },
  albuttsShared: {
    id: 'nudges.notification.albutts.shared',
    defaultMessage: '{who} shared an album with you',
  },
  generic: {
    id: 'nudges.notification.generic',
    defaultMessage: '{who} has something for you in {korner}',
  },
});

const SENTENCES: Record<string, MessageDescriptor | undefined> = {
  'feed.frothed': sentences.feedFrothed,
  'feed.replied': sentences.feedReplied,
  'feed.mentioned': sentences.feedMentioned,
  // Mentions routed straight from FanOutOnWriteService carry these.
  'nudges.mention': sentences.feedMentioned,
  'kommons.backed': sentences.kommonsBacked,
  'kommons.claimed': sentences.kommonsClaimed,
  'kommons.joined': sentences.kommonsJoined,
  'kommons.frothed': sentences.kommonsFrothed,
  'kommons.commented': sentences.kommonsCommented,
  'kalendar.rsvpd_going': sentences.kalendarGoing,
  'kalendar.rsvpd_interested': sentences.kalendarInterested,
  'kalendar.rsvpd_not_going': sentences.kalendarNotGoing,
  'booth.tagged': sentences.boothTagged,
  'booth.went_live': sentences.boothWentLive,
  'booth.shouted': sentences.boothShouted,
  'booth.set_ready': sentences.boothSetReady,
  'booth.sample_asked': sentences.boothSampleAsked,
  'booth.sample_granted': sentences.boothSampleGranted,
  'booth.sample_declined': sentences.boothSampleDeclined,
  'booth.sample_used': sentences.boothSampleUsed,
  'map.challenged': sentences.mapChallenged,
  'map.kustodian_invited': sentences.mapKustodianInvited,
  'map.live_shared': sentences.mapLiveShared,
  'rose.received': sentences.roseReceived,
  'huddle.gathering': sentences.huddleGathering,
  'huddle.kuddle_gathering': sentences.huddleKuddleGathering,
  'wachuneed.offered': sentences.wachuneedOffered,
  'wachuneed.offer_accepted': sentences.wachuneedOfferAccepted,
  'wachuneed.offer_declined': sentences.wachuneedOfferDeclined,
  'wachuneed.offer_cancelled': sentences.wachuneedOfferCancelled,
  'wachuneed.pitched': sentences.wachuneedPitched,
  'wachuneed.pitch_chosen': sentences.wachuneedPitchChosen,
  'wachuneed.pitch_passed': sentences.wachuneedPitchPassed,
  'wachuneed.pitch_delivered': sentences.wachuneedPitchDelivered,
  'wachuneed.pitch_done': sentences.wachuneedPitchDone,
  'wachuneed.brand_listed': sentences.wachuneedBrandListed,
  // No longer sent (the invite went, 2026-10-19); kept so old nudges read.
  'freethedream.invited': sentences.freethedreamInvited,
  'freethedream.mentioned': sentences.freethedreamMentioned,
  'freethedream.mycelium_matched': sentences.freethedreamMyceliumMatched,
  'freethedream.item_suggested': sentences.freethedreamItemSuggested,
  'freethedream.gang_talked': sentences.freethedreamGangTalked,
  'freethedream.gang_updated': sentences.freethedreamGangUpdated,
  'freethedream.gang_invited': sentences.freethedreamGangInvited,
  'freethedream.projekt_begun': sentences.freethedreamProjektBegun,
  'kuestions.answered': sentences.kuestionsAnswered,
  'kuestions.frothed': sentences.kuestionsFrothed,
  'booth.frothed': sentences.boothFrothed,
  'albutts.added_photo': sentences.albuttsAddedPhoto,
  'profile.posted_on': sentences.profilePostedOn,
  'albutts.tagged': sentences.albuttsTagged,
  'albutts.tagged_photo': sentences.albuttsTaggedPhoto,
  'mates.mate_requested': sentences.matesRequested,
  'mates.mate_accepted': sentences.matesAccepted,
  'krew.join_requested': sentences.krewJoinRequested,
  'krew.join_accepted': sentences.krewJoinAccepted,
  'albutts.contribution_requested': sentences.albuttsContributionRequested,
  'albutts.contribution_granted': sentences.albuttsContributionGranted,
  'albutts.shared': sentences.albuttsShared,
};

export const genericSentence = sentences.generic;

// The sentence for a notification, or undefined when the pair is one this
// file does not know (the caller then uses `genericSentence`).
export const sentenceFor = (
  kornerSlug: string,
  verb: string,
): MessageDescriptor | undefined =>
  SENTENCES[`${kornerSlug}.${verb}`] ??
  // An invite to a space reads the same whichever space it is to; the
  // button under it names the space.
  (verb === 'invited' ? sentences.spaceInvited : undefined);

export const whoMessages = defineMessages({
  // "Ana and 2 others" — `count` is how many people beyond the one named.
  andOthers: {
    id: 'nudges.notification.who_and_others',
    defaultMessage:
      '{name} and {count, plural, one {# other} other {# others}}',
  },
});
