import { useEffect, useMemo, useState, useCallback } from 'react';

import { defineMessages, useIntl, FormattedMessage } from 'react-intl';

import { Link, useParams, useHistory, useLocation } from 'react-router-dom';

import AddIcon from '@/material-icons/400-24px/add.svg?react';
import EditIcon from '@/material-icons/400-24px/edit.svg?react';
import GroupIcon from '@/material-icons/400-24px/group.svg?react';
import PersonAddIcon from '@/material-icons/400-24px/person_add.svg?react';
import SettingsIcon from '@/material-icons/400-24px/settings.svg?react';
import { changeComposeKrewTargets } from 'mastodon/actions/compose';
import { apiKrewKuddles, apiSpaceKuddle } from 'mastodon/api/huddle_spaces';
import type { ApiSpaceKuddleJSON } from 'mastodon/api/huddle_spaces';
import {
  apiGetKrew,
  apiGetKrewMembers,
  apiGetKrewActivity,
  apiJoinKrew,
  apiWithdrawKrewJoinRequest,
  apiGetKrewJoinRequests,
  apiAcceptKrewJoinRequest,
  apiDeclineKrewJoinRequest,
  apiInviteToKrew,
  apiAttachKorner,
  isKrewKornerSlug,
} from 'mastodon/api/krew';
import type {
  ApiKrewActivityJSON,
  ApiKrewJSON,
  ApiKrewJoinRequestJSON,
} from 'mastodon/api/krew';
import type { ApiAccountJSON } from 'mastodon/api_types/accounts';
import { AccountMultiSelect } from 'mastodon/components/account_multi_select';
import type { AccountLite } from 'mastodon/components/account_multi_select';
import { AttachmentSection } from 'mastodon/components/attachment_section';
import { Avatar } from 'mastodon/components/avatar';
import { Dashboard } from 'mastodon/components/dashboard';
import type { KronkWheelSpoke } from 'mastodon/components/kronk_wheel';
import {
  KronkWheel,
  KronkWheelCentre,
  KronkWheelCentreGlyph,
} from 'mastodon/components/kronk_wheel';
import { LinkifiedText } from 'mastodon/components/linkified_text';
import { PeopleRow } from 'mastodon/components/people_row';
import { PersonList } from 'mastodon/components/person_row';
import { useComeBackHere } from 'mastodon/components/space_back';
import { SpaceShelf } from 'mastodon/components/space_shelf';
import { Stage } from 'mastodon/components/stage';
import { KuddleFrame } from 'mastodon/features/live/kuddle_frame';
import { HomeKuestions } from 'mastodon/features/questions/home_kuestions';
import { useRegisterPageAction } from 'mastodon/features/ui/components/page_action_context';
import { useKorner } from 'mastodon/hooks/useKorner';
import { kornerIcon } from 'mastodon/hooks/useKornerIcon';
import { createAccountFromServerJSON } from 'mastodon/models/account';
import { useAppDispatch } from 'mastodon/store';

import { KrewAccessMark, requirementSummary } from './krew_access_mark';
import { KrewAlbums } from './krew_albums';
import { KrewChat } from './krew_chat';
import { KrewComingUpBox, KrewNewsBox, KrewNowBox } from './krew_dashboard';
import { KrewEvents } from './krew_events';
import { KrewPosts } from './krew_posts';
import { KrewProjekts } from './krew_projekts';
import { KrewSpaceIcon } from './krew_space_icon';

// Krew page (/hub/krew/:id): identity and the faces, then the Krew's
// spaces, its projekts, its chat, any Kuddle Konnected here as a call
// frame, and its posts (docs/spaces/krew.md, The surfaces). Settings lives
// on the floating space menu. A section shows only once the Krew has that
// thing (Tal, 2026-10-31): a Krew with nothing Konnected is its header, the
// Konnect tile and its posts. The tiles for the projekts, the chat and the
// Kuddle scroll to their section.

// Each space the Krew has on is its own section down the page, a row of
// cards (Tal, 2026-11-08: "when a space is konnected, it should have its own
// section in the krew page, and in it, a similar layout of horizontal
// cards"), and its tile scrolls there. Only spaces with a Krew part get one
// (KREW_PAGE_SPACES); a Krew that turned on another space keeps it, but it
// has nothing to show here yet. People opens from the faces under the
// Krew's name.
type PanelSpace =
  | 'albutts'
  | 'kalendar'
  | 'art'
  | 'cinema'
  | 'booth'
  | 'kronikles';

const messages = defineMessages({
  title: { id: 'krew.detail.title', defaultMessage: 'Krew' },
  loading: { id: 'krew.detail.loading', defaultMessage: 'Loading…' },
  inThisKrew: {
    id: 'krew.detail.in_this_krew',
    defaultMessage: 'In this Krew',
  },
  facesCount: {
    id: 'krew.detail.faces_count',
    defaultMessage: '{count} in this Krew',
  },
  facesAsking: {
    id: 'krew.detail.faces_asking',
    defaultMessage: '{count} asking to join',
  },
  join: { id: 'krew.detail.join', defaultMessage: 'Join' },
  askToJoin: { id: 'krew.detail.ask_to_join', defaultMessage: 'Ask to join' },
  askHint: {
    id: 'krew.detail.ask_hint',
    defaultMessage: 'Anyone in this Krew can let you in.',
  },
  asked: {
    id: 'krew.detail.asked',
    defaultMessage:
      "You've asked to join. You'll get a nudge when someone lets you in.",
  },
  withdraw: {
    id: 'krew.detail.withdraw',
    defaultMessage: 'Take back my request',
  },
  needsHeading: {
    id: 'krew.detail.needs_heading',
    defaultMessage: 'To join:',
  },
  inviteOnlyHint: {
    id: 'krew.detail.invite_only_hint',
    defaultMessage: 'You need an invite from someone in this Krew to join.',
  },
  invitePeople: {
    id: 'krew.detail.invite_people',
    defaultMessage: 'Invite people',
  },
  inviteHint: {
    id: 'krew.detail.invite_people_hint',
    defaultMessage:
      'They get a request in their Nudges. Nobody joins without choosing to.',
  },
  sendInvites: {
    id: 'krew.detail.send_invites',
    defaultMessage: 'Send invites',
  },
  invitesSent: {
    id: 'krew.detail.invites_sent',
    defaultMessage:
      '{count, plural, one {Invite sent.} other {# invites sent.}}',
  },
  invitesNone: {
    id: 'krew.detail.invites_none',
    defaultMessage: "Nobody new to invite: they're already in, or can't be.",
  },
  cancel: { id: 'krew.detail.cancel', defaultMessage: 'Cancel' },
  requests: {
    id: 'krew.detail.requests',
    defaultMessage: 'Asking to join',
  },
  accept: { id: 'krew.detail.request_accept', defaultMessage: 'Let them in' },
  decline: { id: 'krew.detail.request_decline', defaultMessage: 'Decline' },
  projektsTile: { id: 'krew.detail.tile.projekts', defaultMessage: 'Projekts' },
  chatTile: { id: 'krew.detail.tile.chat', defaultMessage: 'Chat' },
  kuestions: { id: 'krew.detail.kuestions', defaultMessage: 'Kuestions' },
  projektKuddles: {
    id: 'krew.detail.projekt_kuddles',
    defaultMessage: 'In its projekts',
  },
  kuddleHere: {
    id: 'krew.detail.kuddle_here',
    defaultMessage:
      '{count, plural, =0 {Nobody in it} one {# in it now} other {# in it now}}',
  },
  kuddles: {
    id: 'krew.detail.kuddles',
    defaultMessage: '{count, plural, one {Kuddle} other {Kuddles}}',
  },
  editKrew: { id: 'krew.detail.edit', defaultMessage: 'Edit Krew' },
  people: { id: 'krew.detail.spoke.people', defaultMessage: 'People' },
  kuddleSpoke: { id: 'krew.detail.spoke.kuddle', defaultMessage: 'Kuddle' },
  settings: { id: 'krew.detail.spoke.settings', defaultMessage: 'Settings' },
  archived: { id: 'krew.detail.archived', defaultMessage: 'archived' },
  postTo: { id: 'krew.detail.post_to', defaultMessage: 'Post to {krew}' },
});

const initial = (name: string): string => {
  const first = name.trim().charAt(0);
  return first.length === 0 ? 'K' : first.toUpperCase();
};

// The faces under the Krew's name: a few of the people in it as the
// standard PeopleRow, how many, and for members how many are asking to
// join. Tapping them opens People below the grid (decisions.md,
// 2026-10-18), so the pictures aren't links of their own.
const Faces: React.FC<{
  members: ApiAccountJSON[];
  count: number;
  asking: number;
  open: boolean;
  onToggle: () => void;
}> = ({ members, count, asking, open, onToggle }) => {
  const intl = useIntl();
  return (
    <button
      type='button'
      className={`krew-detail__faces${open ? ' krew-detail__faces--open' : ''}`}
      onClick={onToggle}
      aria-pressed={open}
    >
      <PeopleRow people={members} total={count} linked={false} />
      <span className='krew-detail__faces-count'>
        {intl.formatMessage(messages.facesCount, { count })}
      </span>
      {asking > 0 && (
        <span className='krew-detail__faces-asking'>
          {intl.formatMessage(messages.facesAsking, { count: asking })}
        </span>
      )}
    </button>
  );
};

// Someone waiting to be let into the Krew. Any member can answer.
const JoinRequestRow: React.FC<{
  request: ApiKrewJoinRequestJSON;
  busy: boolean;
  onAccept: (requestId: string) => void;
  onDecline: (requestId: string) => void;
}> = ({ request, busy, onAccept, onDecline }) => {
  const model = createAccountFromServerJSON(request.account);
  const handleAccept = useCallback(() => {
    onAccept(request.id);
  }, [request.id, onAccept]);
  const handleDecline = useCallback(() => {
    onDecline(request.id);
  }, [request.id, onDecline]);
  return (
    <li className='krew-detail__request'>
      <Link
        to={`/@${request.account.acct}`}
        className='krew-detail__request-who'
      >
        <Avatar account={model} size={36} />
        <span className='krew-detail__request-name'>
          {model.display_name || request.account.username}
        </span>
        <span className='krew-detail__request-acct'>
          @{request.account.acct}
        </span>
      </Link>
      <div className='krew-detail__request-actions'>
        <button
          type='button'
          className='krew-detail__btn krew-detail__btn--primary'
          onClick={handleAccept}
          disabled={busy}
        >
          <FormattedMessage {...messages.accept} />
        </button>
        <button
          type='button'
          className='krew-detail__btn krew-detail__btn--ghost'
          onClick={handleDecline}
          disabled={busy}
        >
          <FormattedMessage {...messages.decline} />
        </button>
      </div>
    </li>
  );
};

// For something with its own section further down the page (a space, the
// projekts, the chat, a Kuddle): tapping its square scrolls there.
export const scrollToSection = (target: string) => {
  document
    .getElementById(target)
    ?.scrollIntoView({ behavior: 'smooth', block: 'start' });
};

// A small square under a page's title, beside what it's Konnected to
// (`<AttachmentSection squares>`; Tal, 2026-11-26).
export const JumpSquare: React.FC<{
  slug: string;
  target: string;
  label: string;
  // A tool's own icon (a projekt's Schedule), not its korner's.
  material?: string;
}> = ({ slug, target, label, material }) => {
  const handle = useCallback(() => {
    scrollToSection(target);
  }, [target]);
  return (
    <li>
      <button
        type='button'
        className='konnected-square'
        onClick={handle}
        aria-label={label}
        title={label}
      >
        <KrewSpaceIcon
          slug={slug}
          material={material}
          className='konnected-square__icon'
        />
      </button>
    </li>
  );
};

// Where each section is, for its tile.
const SECTION_IDS = {
  projekts: 'krew-projekts',
  kuestions: 'krew-kuestions',
  chat: 'krew-chat',
  kuddles: 'krew-kuddles',
} as const;
const spaceSectionId = (slug: PanelSpace) => `krew-space-${slug}`;

// The spaces with a section of their own, in page order. The works are a
// Krew's Gallery, Films, Music and Kronikles (decisions.md, 2026-11-08).
const PANEL_SPACES: readonly PanelSpace[] = [
  'albutts',
  'kalendar',
  'art',
  'cinema',
  'booth',
  'kronikles',
];

// Put the page's sections in the order the Krew's members arranged
// (`section_order`, saved from Settings); the rest follow in their usual
// order. Each entry is [key, section], the section false when not shown.
export const arrangeSections = (
  order: readonly string[] | undefined,
  sections: [string, React.ReactNode][],
): React.ReactNode[] => {
  const rank = (key: string) => {
    const at = order?.indexOf(key) ?? -1;
    return at === -1 ? Number.MAX_SAFE_INTEGER : at;
  };
  return sections
    .map((entry, index) => ({ entry, index }))
    .sort((x, y) => rank(x.entry[0]) - rank(y.entry[0]) || x.index - y.index)
    .map(({ entry }) => entry[1]);
};

// Spaces Konnect turns on when picked rather than linking one record (the
// grid says `space`). Its section then has New and Add existing (Tal,
// 2026-11-08: "connecting kalendar opens the space and can either create a
// new event or konnect an event").
const TURN_ON_SPACES = [
  'kuestions',
  'albutts',
  'kalendar',
  'art',
  'cinema',
  'booth',
  'kronikles',
  'huddle',
] as const;

// What a Krew calls its works space.
const spaceNames = defineMessages({
  art: { id: 'krew.space.gallery', defaultMessage: 'Gallery' },
  cinema: { id: 'krew.space.films', defaultMessage: 'Films' },
  booth: { id: 'krew.space.music', defaultMessage: 'Music' },
  kronikles: { id: 'krew.space.kronikles', defaultMessage: 'Kronikles' },
});
const spaceName = (slug: PanelSpace) =>
  slug === 'art' ||
  slug === 'cinema' ||
  slug === 'booth' ||
  slug === 'kronikles'
    ? spaceNames[slug]
    : null;

// What a space's tile and section are called: a work's Krew name, else
// the korner's own.
const useSpaceLabel = (slug: PanelSpace) => {
  const intl = useIntl();
  const korner = useKorner(slug);
  const own = spaceName(slug);
  return own ? intl.formatMessage(own) : (korner?.name ?? slug);
};

const SpaceSquare: React.FC<{ slug: PanelSpace }> = ({ slug }) => (
  <JumpSquare
    slug={slug}
    target={spaceSectionId(slug)}
    label={useSpaceLabel(slug)}
  />
);

const WorkSection: React.FC<{
  slug: PanelSpace;
  krewId: string;
  canAdd: boolean;
}> = ({ slug, krewId, canAdd }) => (
  <SpaceShelf
    homeSlug='krew'
    homeId={krewId}
    korner={slug}
    id={spaceSectionId(slug)}
    title={useSpaceLabel(slug)}
    canAdd={canAdd}
  />
);

export const KrewDetail = () => {
  const intl = useIntl();
  const { id } = useParams<{ id?: string }>();
  const history = useHistory();
  const location = useLocation();
  // An invite link carries the Krew's token as `?k=`; sent with Join, it is
  // what lets someone into an invite-only Krew.
  const inviteToken = new URLSearchParams(location.search).get('k');
  const dispatch = useAppDispatch();
  const [krew, setKrew] = useState<ApiKrewJSON | null>(null);
  const [members, setMembers] = useState<ApiAccountJSON[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [requests, setRequests] = useState<ApiKrewJoinRequestJSON[]>([]);
  const [inviteOpen, setInviteOpen] = useState(false);
  const [invitees, setInvitees] = useState<AccountLite[]>([]);
  const [inviteNote, setInviteNote] = useState<string | null>(null);
  const [activity, setActivity] = useState<ApiKrewActivityJSON | null>(null);
  // Whether People is open under the Krew's name. It isn't, on arrival.
  const [peopleOpen, setPeopleOpen] = useState(false);
  useEffect(() => {
    setPeopleOpen(false);
  }, [id]);

  const refetch = useCallback(async () => {
    if (!id) return;
    setError(null);
    try {
      const [k, m] = await Promise.all([
        apiGetKrew(id, inviteToken),
        apiGetKrewMembers(id, inviteToken),
      ]);
      setKrew(k);
      setMembers(m);
    } catch (e: unknown) {
      setError(e instanceof Error ? e.message : String(e));
    }
  }, [id, inviteToken]);

  useEffect(() => {
    void refetch();
  }, [refetch]);

  // Members see who is waiting to be let in. Refetched whenever the count
  // on the Krew changes (a request arrived, or one was answered).
  const isMember = Boolean(krew?.viewer_role);
  const requestCount = krew?.join_request_count ?? 0;

  // The Krew's chat is a space it Konnects (decisions.md, 2026-10-31): a
  // Krew without one has no chat on the page.
  const chatOn = Boolean(krew?.korners.includes('nudges'));
  // Kuestions is a space the Krew turns on (decisions.md, 2026-11-08).
  const kuestionsOn = Boolean(krew?.korners.includes('kuestions'));

  // What's new and the chat, for members: the dashboard's What's new box
  // and the chat section, when the Krew has one. `cancelled` drops a late
  // answer for a Krew you've already left, so moving quickly between Krews
  // can't show the previous one's. Non-fatal: the page works without it.
  useEffect(() => {
    setActivity(null);
    if (!id || !isMember) return undefined;
    let cancelled = false;
    apiGetKrewActivity(id)
      .then((next) => {
        if (!cancelled) setActivity(next);
      })
      .catch(() => {
        // Nothing to show; the rest of the page stands.
      });
    return () => {
      cancelled = true;
    };
  }, [id, isMember]);
  const handleChatRead = useCallback(() => {
    setActivity((prev) =>
      prev ? { ...prev, chat: { ...prev.chat, unread: 0 } } : prev,
    );
  }, []);
  useEffect(() => {
    if (!id || !isMember || requestCount === 0) {
      setRequests([]);
      return undefined;
    }
    let cancelled = false;
    apiGetKrewJoinRequests(id)
      .then((list) => {
        if (!cancelled) setRequests(list);
      })
      .catch(() => {
        if (!cancelled) setRequests([]);
      });
    return () => {
      cancelled = true;
    };
  }, [id, isMember, requestCount]);

  // Runs a call that answers with the Krew, and shows the answer.
  const runKrewAction = useCallback(
    (action: () => Promise<ApiKrewJSON>, after?: () => void) => {
      setBusy(true);
      setError(null);
      action()
        .then((updated) => {
          setKrew(updated);
          after?.();
        })
        .catch((e: unknown) => {
          setError(e instanceof Error ? e.message : String(e));
        })
        .finally(() => {
          setBusy(false);
        });
    },
    [],
  );

  // Join, or for an `approval` Krew ask to join. A new member also needs
  // the faces refreshed.
  const handleJoin = useCallback(() => {
    if (!id) return;
    runKrewAction(
      () => apiJoinKrew(id, inviteToken),
      () => void refetch(),
    );
  }, [id, inviteToken, refetch, runKrewAction]);

  const handleWithdraw = useCallback(() => {
    if (!id) return;
    runKrewAction(() => apiWithdrawKrewJoinRequest(id));
  }, [id, runKrewAction]);

  const handleAcceptRequest = useCallback(
    (requestId: string) => {
      if (!id) return;
      runKrewAction(
        () => apiAcceptKrewJoinRequest(id, requestId),
        () => void refetch(),
      );
    },
    [id, refetch, runKrewAction],
  );

  const handleDeclineRequest = useCallback(
    (requestId: string) => {
      if (!id) return;
      runKrewAction(() => apiDeclineKrewJoinRequest(id, requestId));
    },
    [id, runKrewAction],
  );

  const toggleInvite = useCallback(() => {
    setInviteOpen((v) => !v);
    setInviteNote(null);
  }, []);

  const handleSendInvites = useCallback(() => {
    if (!id || invitees.length === 0) return;
    setBusy(true);
    setError(null);
    apiInviteToKrew(
      id,
      invitees.map((a) => a.id),
    )
      .then((res) => {
        const count = res.invited_account_ids.length;
        setInviteNote(
          count > 0
            ? intl.formatMessage(messages.invitesSent, { count })
            : intl.formatMessage(messages.invitesNone),
        );
        setInvitees([]);
        setInviteOpen(false);
      })
      .catch((e: unknown) => {
        setError(e instanceof Error ? e.message : String(e));
      })
      .finally(() => {
        setBusy(false);
      });
  }, [id, invitees, intl]);

  // The way in for someone not in the Krew. A valid invite link joins any
  // Krew directly; the server checks the token, so holding one is enough to
  // offer Join.
  const hasInviteLink = Boolean(inviteToken);
  const asksToJoin = krew?.access === 'approval' && !hasInviteLink;
  const needsInvite = krew?.access === 'invite_only' && !hasInviteLink;
  const canJoinNow = Boolean(krew) && !asksToJoin && !needsInvite;
  // In the order the members arranged, so the tiles at the top match the
  // sections below them.
  const shownSpaces = krew
    ? PANEL_SPACES.filter((slug) => krew.korners.includes(slug)).sort(
        (x, y) =>
          (krew.section_order.indexOf(x) + 1 || PANEL_SPACES.length + 1) -
          (krew.section_order.indexOf(y) + 1 || PANEL_SPACES.length + 1),
      )
    : [];
  const togglePeople = useCallback(() => {
    setPeopleOpen((now) => !now);
  }, []);

  // A member sees the Krew's albums and events in the Albutts and Kalendar
  // tiles, so the Konnected tiles beside them leave those two spaces out
  // and each album or event shows once (decisions.md, 2026-10-22).
  // Its projekts have their own section below, so they aren't tiles too.
  // Its Kuddles are a section of their own, not tiles (Tal, 2026-11-10):
  // the Krew's own Kuddle as a call frame, then its projekts' and
  // Komponents' as cards. Kuddles Konnected before stay off the tiles too.
  const konnectedSkip = [
    ...(isMember ? shownSpaces : []),
    'freethedream',
    'huddle',
  ];
  const [kuddles, setKuddles] = useState<ApiSpaceKuddleJSON[]>([]);
  const [projektCount, setProjektCount] = useState(0);
  const kuddleKrewId = isMember ? krew?.id : undefined;
  const loadKuddles = useCallback(() => {
    if (!kuddleKrewId) return Promise.resolve();
    return apiKrewKuddles(kuddleKrewId)
      .then(setKuddles)
      .catch(() => undefined);
  }, [kuddleKrewId]);
  useEffect(() => {
    setKuddles([]);
    setProjektCount(0);
  }, [id]);
  useEffect(() => {
    void loadKuddles();
  }, [loadKuddles]);
  const ownKuddle = kuddles.find((k) => k.space?.kind === 'krew');
  const otherKuddles = kuddles.filter((k) => k.space?.kind !== 'krew');

  // A space that is a Krew's own rather than a record (Kuestions; manifest
  // grid `space`, TURN_ON_SPACES) is turned on when it is picked in Konnect.
  const spaceKrewId = krew?.id;
  // Once on, the page goes to its section, New and Add existing first.
  const [scrollTarget, setScrollTarget] = useState<string | null>(null);
  const turnOnSpace = useCallback(
    async (slug: string) => {
      // Konnect → Kuddle makes the Krew's own Kuddle, or goes to it.
      if (spaceKrewId && slug === 'huddle') {
        await apiSpaceKuddle({ krew_id: spaceKrewId });
        await loadKuddles();
        setScrollTarget(SECTION_IDS.kuddles);
        return;
      }
      if (!spaceKrewId || !isKrewKornerSlug(slug)) return;
      setKrew(await apiAttachKorner(spaceKrewId, slug));
      setScrollTarget(
        slug === 'kuestions'
          ? SECTION_IDS.kuestions
          : spaceSectionId(slug as PanelSpace),
      );
    },
    [spaceKrewId, loadKuddles],
  );
  useEffect(() => {
    if (!scrollTarget) return;
    const frame = requestAnimationFrame(() => {
      scrollToSection(scrollTarget);
      setScrollTarget(null);
    });
    return () => {
      cancelAnimationFrame(frame);
    };
  }, [scrollTarget, krew, kuddles]);

  const frameKuestions = useCallback(
    (row: React.ReactNode, title: React.ReactNode) => (
      <section
        id={SECTION_IDS.kuestions}
        className='krew-detail__section krew-detail__kuestions'
      >
        <h3 className='korner-section-heading'>{title}</h3>
        {row}
      </section>
    ),
    [],
  );

  // Squares for what has its own section further down: tapping one
  // scrolls there.
  const jumpSquares = [
    ...(projektCount > 0
      ? [
          <JumpSquare
            key='projekts'
            slug='freethedream'
            target={SECTION_IDS.projekts}
            label={intl.formatMessage(messages.projektsTile)}
          />,
        ]
      : []),
    ...(isMember && kuestionsOn
      ? [
          <JumpSquare
            key='kuestions'
            slug='kuestions'
            target={SECTION_IDS.kuestions}
            label={intl.formatMessage(messages.kuestions)}
          />,
        ]
      : []),
    ...(chatOn
      ? [
          <JumpSquare
            key='chat'
            slug='nudges'
            target={SECTION_IDS.chat}
            label={intl.formatMessage(messages.chatTile)}
          />,
        ]
      : []),
    ...(kuddles.length > 0
      ? [
          <JumpSquare
            key='kuddles'
            slug='huddle'
            target={SECTION_IDS.kuddles}
            label={intl.formatMessage(messages.kuddles, {
              count: kuddles.length,
            })}
          />,
        ]
      : []),
  ];

  // The + moon makes something for the Krew in whichever space is open, with
  // the normal composer: a post, an album, an event.
  const krewId = krew?.id;
  const krewName = krew?.name ?? '';
  const plus = useMemo(() => {
    if (!krewId || peopleOpen) return null;
    return {
      label: intl.formatMessage(messages.postTo, { krew: krewName }),
      go: () => {
        dispatch(changeComposeKrewTargets([krewId]));
        history.push('/publish');
      },
    };
  }, [krewId, krewName, peopleOpen, intl, history, dispatch]);
  useRegisterPageAction(
    plus
      ? { key: 'post', label: plus.label, icon: AddIcon, iconId: 'add' }
      : null,
    plus?.go ?? null,
    isMember && !krew?.archived && plus !== null,
  );

  // Any member edits the Krew (decisions.md, 2026-10-17), in its settings.
  const krewSlug = krew?.slug;

  // An event, a piece of musik or anything else opened from here lives in
  // its own korner; its back badge comes back to this Krew.
  useComeBackHere(
    krewSlug ? { href: `/hub/krew/${krewSlug}`, label: krewName } : null,
  );
  const goEdit = useCallback(() => {
    if (krewSlug) history.push(`/hub/krew/${krewSlug}/settings`);
  }, [krewSlug, history]);
  useRegisterPageAction(
    {
      key: 'edit',
      label: intl.formatMessage(messages.editKrew),
      icon: EditIcon,
      iconId: 'edit',
    },
    goEdit,
    isMember && Boolean(krewSlug) && !krew?.archived,
  );

  // The wheel round the Krew's photo on its dashboard (Tal, 2026-12-15):
  // who is in it, and for members a way to invite, its chat and Kuddle
  // when it has them, and its settings.
  const ownKuddleId = ownKuddle?.id;
  const krewArchived = Boolean(krew?.archived);
  const spokes = useMemo<KronkWheelSpoke[]>(() => {
    const list: KronkWheelSpoke[] = [
      {
        key: 'people',
        label: intl.formatMessage(messages.people),
        icon: GroupIcon,
        onClick: togglePeople,
      },
    ];
    if (!isMember) return list;
    if (!krewArchived)
      list.push({
        key: 'invite',
        label: intl.formatMessage(messages.invitePeople),
        icon: PersonAddIcon,
        onClick: () => {
          setPeopleOpen(true);
          setInviteOpen(true);
        },
      });
    if (chatOn)
      list.push({
        key: 'chat',
        label: intl.formatMessage(messages.chatTile),
        icon: kornerIcon('nudges'),
        onClick: () => {
          scrollToSection(SECTION_IDS.chat);
        },
      });
    if (ownKuddleId)
      list.push({
        key: 'kuddle',
        label: intl.formatMessage(messages.kuddleSpoke),
        icon: kornerIcon('huddle'),
        onClick: () => {
          scrollToSection(SECTION_IDS.kuddles);
        },
      });
    if (!krewArchived)
      list.push({
        key: 'settings',
        label: intl.formatMessage(messages.settings),
        icon: SettingsIcon,
        onClick: goEdit,
      });
    return list;
  }, [intl, isMember, krewArchived, chatOn, ownKuddleId, togglePeople, goEdit]);

  return (
    <Stage label={krew?.name ?? intl.formatMessage(messages.title)}>
      <div className='scrollable krew-detail'>
        {error && <p className='krew-detail__error'>{error}</p>}

        {!krew && !error && (
          <p className='krew-detail__loading'>
            <FormattedMessage {...messages.loading} />
          </p>
        )}

        {krew && (
          <>
            <header className='krew-detail__header'>
              <div className='krew-detail__identity'>
                <h1 className='krew-detail__name'>
                  {krew.name}
                  <KrewAccessMark
                    access={krew.access}
                    className='krew-detail__marker'
                  />
                </h1>
                <div className='krew-detail__submeta'>
                  <span className='krew-detail__slug'>@{krew.slug}</span>
                  {krew.archived && (
                    <span className='krew-detail__archived-badge'>
                      <FormattedMessage {...messages.archived} />
                    </span>
                  )}
                </div>
              </div>
            </header>

            {krew.description && (
              <p className='krew-detail__description'>
                <LinkifiedText text={krew.description} />
              </p>
            )}

            <Faces
              members={members}
              count={krew.member_count}
              asking={isMember ? requestCount : 0}
              open={peopleOpen}
              onToggle={togglePeople}
            />

            {/* The Krew's dashboard, on the shared `<Dashboard>` as Me's is
                (Tal, 2026-12-15: "a standard, recognisable layout for
                dashboards across kronk"): what it has and what it's
                Konnected to as squares along the top, What's new | the
                wheel round its photo | Happening now, then Coming up.
                Someone not in it sees the photo and the squares. */}
            <Dashboard
              className='krew-dash'
              top={
                <AttachmentSection
                  korner='krew'
                  recordId={krew.id}
                  canManage={isMember && !krew.archived}
                  excludeSlugs={konnectedSkip}
                  leading={
                    isMember
                      ? [
                          ...shownSpaces.map((slug) => (
                            <SpaceSquare key={slug} slug={slug} />
                          )),
                          ...jumpSquares,
                        ]
                      : undefined
                  }
                  onTurnOnSpace={turnOnSpace}
                  turnOnSlugs={TURN_ON_SPACES}
                  squares
                />
              }
              left={
                isMember ? (
                  <KrewNewsBox
                    activity={activity}
                    chatOn={chatOn}
                    chatTo={
                      activity
                        ? `/nudges/${activity.chat.conversation_id}`
                        : '/nudges'
                    }
                  />
                ) : undefined
              }
              centre={
                <KronkWheel spokes={spokes} label={krew.name}>
                  <KronkWheelCentre ariaLabel={krew.name}>
                    {krew.image_url ? (
                      <img
                        src={krew.image_url}
                        alt=''
                        aria-hidden
                        className='kronk-wheel__centre-avatar'
                      />
                    ) : (
                      <KronkWheelCentreGlyph>
                        {initial(krew.name)}
                      </KronkWheelCentreGlyph>
                    )}
                  </KronkWheelCentre>
                </KronkWheel>
              }
              right={isMember ? <KrewNowBox kuddles={kuddles} /> : undefined}
              bottom={
                isMember ? (
                  <KrewComingUpBox krewId={krew.id} kuestionsOn={kuestionsOn} />
                ) : undefined
              }
            />

            {/* Members reach Settings (which carries Leave) via the floating
                Ж bubble. Someone not in the Krew gets the one way in that
                its access allows, up here where it can be seen. */}
            {!krew.archived && !krew.viewer_role && (
              <div className='krew-detail__actions'>
                {krew.viewer_requested && !canJoinNow && (
                  <>
                    <p className='krew-detail__section-hint'>
                      <FormattedMessage {...messages.asked} />
                    </p>
                    <button
                      type='button'
                      onClick={handleWithdraw}
                      disabled={busy}
                      className='krew-detail__btn krew-detail__btn--ghost'
                    >
                      <FormattedMessage {...messages.withdraw} />
                    </button>
                  </>
                )}
                {!krew.viewer_requested && asksToJoin && (
                  <>
                    <button
                      type='button'
                      onClick={handleJoin}
                      disabled={busy}
                      className='krew-detail__btn krew-detail__btn--primary'
                    >
                      <FormattedMessage {...messages.askToJoin} />
                    </button>
                    <p className='krew-detail__section-hint'>
                      <FormattedMessage {...messages.askHint} />
                    </p>
                  </>
                )}
                {krew.access === 'requirement_gated' &&
                  !hasInviteLink &&
                  krew.requirements.length > 0 && (
                    <div className='krew-detail__needs'>
                      <p className='krew-detail__section-hint'>
                        <FormattedMessage {...messages.needsHeading} />
                      </p>
                      <ul className='krew-detail__needs-list'>
                        {krew.requirements.map((req) => (
                          <li key={req.id}>{requirementSummary(req, intl)}</li>
                        ))}
                      </ul>
                    </div>
                  )}
                {canJoinNow && (
                  <button
                    type='button'
                    onClick={handleJoin}
                    disabled={busy}
                    className='krew-detail__btn krew-detail__btn--primary'
                  >
                    <FormattedMessage {...messages.join} />
                  </button>
                )}
                {needsInvite && (
                  <p className='krew-detail__section-hint'>
                    <FormattedMessage {...messages.inviteOnlyHint} />
                  </p>
                )}
              </div>
            )}

            {peopleOpen && (
              <section className='krew-detail__section krew-detail__people'>
                {isMember && requests.length > 0 && (
                  <>
                    <h3 className='korner-section-heading'>
                      <FormattedMessage {...messages.requests} />
                      <span className='krew-detail__count'>
                        {requests.length}
                      </span>
                    </h3>
                    <ul className='krew-detail__requests'>
                      {requests.map((request) => (
                        <JoinRequestRow
                          key={request.id}
                          request={request}
                          busy={busy}
                          onAccept={handleAcceptRequest}
                          onDecline={handleDeclineRequest}
                        />
                      ))}
                    </ul>
                  </>
                )}

                <h3 className='korner-section-heading'>
                  <FormattedMessage {...messages.inThisKrew} />
                  <span className='krew-detail__count'>
                    {krew.member_count}
                  </span>
                </h3>
                {isMember && !krew.archived && (
                  <div className='krew-detail__invite'>
                    {!inviteOpen && (
                      <button
                        type='button'
                        onClick={toggleInvite}
                        className='krew-detail__btn krew-detail__btn--secondary'
                      >
                        <FormattedMessage {...messages.invitePeople} />
                      </button>
                    )}
                    {inviteNote && (
                      <p className='krew-detail__section-hint' role='status'>
                        {inviteNote}
                      </p>
                    )}
                    {inviteOpen && (
                      <div className='krew-detail__invite-panel'>
                        <p className='krew-detail__section-hint'>
                          <FormattedMessage {...messages.inviteHint} />
                        </p>
                        <AccountMultiSelect
                          value={invitees}
                          onChange={setInvitees}
                          disabled={busy}
                        />
                        <div className='krew-detail__actions'>
                          <button
                            type='button'
                            onClick={handleSendInvites}
                            disabled={busy || invitees.length === 0}
                            className='krew-detail__btn krew-detail__btn--primary'
                          >
                            <FormattedMessage {...messages.sendInvites} />
                          </button>
                          <button
                            type='button'
                            onClick={toggleInvite}
                            disabled={busy}
                            className='krew-detail__btn krew-detail__btn--ghost'
                          >
                            <FormattedMessage {...messages.cancel} />
                          </button>
                        </div>
                      </div>
                    )}
                  </div>
                )}
                <PersonList people={members} />
              </section>
            )}

            {/* Each space it has on as its own section of cards, then its
                projekts, Kuestions, chat and Kuddles, in the order its
                members arranged in Settings. */}
            {arrangeSections(krew.section_order, [
              ...(isMember
                ? shownSpaces.map((slug): [string, React.ReactNode] => [
                    slug,
                    slug === 'kalendar' ? (
                      <KrewEvents
                        key={slug}
                        krewId={krew.id}
                        id={spaceSectionId(slug)}
                        canAdd={!krew.archived}
                      />
                    ) : slug === 'albutts' ? (
                      <KrewAlbums
                        key={slug}
                        krewId={krew.id}
                        id={spaceSectionId(slug)}
                        canAdd={!krew.archived}
                      />
                    ) : (
                      <WorkSection
                        key={slug}
                        slug={slug}
                        krewId={krew.id}
                        canAdd={!krew.archived}
                      />
                    ),
                  ])
                : []),
              [
                'projekts',
                <KrewProjekts
                  key='projekts'
                  id={SECTION_IDS.projekts}
                  krewId={krew.id}
                  canStart={isMember && !krew.archived}
                  onCount={setProjektCount}
                />,
              ],
              [
                'kuestions',
                isMember && kuestionsOn && (
                  <HomeKuestions
                    key='kuestions'
                    home={{ kind: 'krew', id: krew.id }}
                    canAsk={!krew.archived}
                    frame={frameKuestions}
                  />
                ),
              ],
              [
                'nudges',
                isMember && chatOn && activity && (
                  <KrewChat
                    key='nudges'
                    conversationId={activity.chat.conversation_id}
                    onRead={handleChatRead}
                  />
                ),
              ],
              [
                'kuddles',
                isMember && kuddles.length > 0 && (
                  <section
                    key='kuddles'
                    id={SECTION_IDS.kuddles}
                    className='krew-detail__section krew-detail__kuddles'
                  >
                    <h3 className='korner-section-heading'>
                      {intl.formatMessage(messages.kuddles, {
                        count: kuddles.length,
                      })}
                    </h3>
                    {ownKuddle && (
                      <KuddleFrame
                        roomId={ownKuddle.id}
                        showKind={false}
                        notesFor={{
                          slug: 'krew',
                          id: krew.id,
                          krewId: krew.id,
                        }}
                      />
                    )}
                    {otherKuddles.length > 0 && (
                      <SpaceShelf
                        homeSlug='krew'
                        homeId={krew.id}
                        korner='huddle'
                        title={intl.formatMessage(messages.projektKuddles)}
                        canAdd={false}
                        cards={otherKuddles.map((k) => ({
                          key: k.id,
                          id: k.id,
                          to: k.space
                            ? `/hub/freethedream/p/${k.space.id}`
                            : `/hub/huddle/kuddle/${k.id}`,
                          title: k.space?.name ?? k.name,
                          meta: intl.formatMessage(messages.kuddleHere, {
                            count: k.occupancy,
                          }),
                        }))}
                      />
                    )}
                  </section>
                ),
              ],
            ])}

            {/* A Konnected record with something to show (a Place's map)
                keeps a section of its own; its square is under the
                Krew's name with the rest. */}
            <AttachmentSection
              korner='krew'
              recordId={krew.id}
              excludeSlugs={konnectedSkip}
              cardsOnly
            />

            {/* The Krew's posts, last, so the page scrolls on into them. */}
            {isMember && <KrewPosts krewId={krew.id} />}
          </>
        )}
      </div>
    </Stage>
  );
};
