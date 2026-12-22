import { Fragment, useCallback, useEffect, useState } from 'react';

import { defineMessages, FormattedMessage, useIntl } from 'react-intl';

import { Link, useHistory, useParams } from 'react-router-dom';

import DeleteIcon from '@/material-icons/400-24px/delete.svg?react';
import EditIcon from '@/material-icons/400-24px/edit.svg?react';
import MergeIcon from '@/material-icons/400-24px/unfold_less.svg?react';
import {
  apiFtdProject,
  apiFtdProjectAction,
  apiFtdMergeProject,
  apiFtdRemoveProject,
  apiFtdSeen,
  apiFtdTurnOnSpace,
  apiFtdChat,
  FTD_SPACES,
} from 'mastodon/api/freethedream';
import { apiSpaceKuddle } from 'mastodon/api/huddle_spaces';
import type { FtdProject, FtdSpace } from 'mastodon/api_types/freethedream';
import { AttachmentSection } from 'mastodon/components/attachment_section';
import { ConfirmDialog } from 'mastodon/components/confirm_dialog';
import { KornerActionBar } from 'mastodon/components/korner_action_bar';
import { KornerDetail } from 'mastodon/components/korner_detail';
import { KornerMeta } from 'mastodon/components/korner_meta';
import { KornerPill } from 'mastodon/components/korner_pill';
import { LinkifiedText } from 'mastodon/components/linkified_text';
import { PartOf } from 'mastodon/components/part_of';
import type { PartOfHome } from 'mastodon/components/part_of';
import { PeopleRow } from 'mastodon/components/people_row';
import { useSpaceBack } from 'mastodon/components/space_back';
import { SpaceShelf } from 'mastodon/components/space_shelf';
import { KrewChat } from 'mastodon/features/krew/krew_chat';
import {
  arrangeSections,
  JumpSquare,
  scrollToSection,
} from 'mastodon/features/krew/krew_detail';
import { KuddleFrame } from 'mastodon/features/live/kuddle_frame';
import { HomeKuestions } from 'mastodon/features/questions/home_kuestions';
import { useRegisterPageAction } from 'mastodon/features/ui/components/page_action_context';
import { useNamedLink } from 'mastodon/hooks/useNamedLink';

import { act } from './act';
import { Checklist } from './checklist';
import { eventMapHref, eventWhen, ProjectEvents } from './event_card';
import { Fractals, fractalSectionId } from './fractals';
import { GangInvite } from './gang_invite';
import { Yours } from './overview';
import { ProjectComposer } from './project_composer';
import { ProjectSchedules } from './project_schedules';
import { itemPath, Loading, projectPath, Section, useLoaded } from './shared';
import { ThresholdMeter } from './threshold_meter';
import { Updates } from './updates';
import { Wheel } from './wheel';
import type { Spoke } from './wheel';

// A projekt, a Komponent (a gang in the code) or a fractal, on one page.
// A projekt's page leads with its wheel (Tal, 2026-11-26): the projekt in
// the middle with its Komponents as spokes, each opening its page. Its
// dashboard is under it (Kommons "Dashboard", Tal, 2026-11-30; the wheel
// back on top, 2026-12-01): what's going on across the whole projekt, its
// people, its chat and its Activity, and what's yours in it beside them
// on a wide screen (Kommons "Wide screen", 2026-12-11, which took away the
// sidebar of pages it had from 2026-11-30). No joining, and Done, Hand over and Remove are
// off the page (Tal, 2026-10-30).
//
// A Komponent's page leads with its wheel too: its elements (fractals in
// the code) as spokes, each scrolling down to its section.
//
// A gang's page is its overview at a lower level (Tal, 2026-10-15): who's
// in it first, then its checklist and its elements (Kitchen → Cooking,
// Cleaning, Storage, Logistics), Getting together, Activity and Talk.
// Kuestions are the projekt's, not a Komponent's (Tal, 2026-11-08). Thing Bringing, Actualise, On offer and Depends on are off the
// page, to come back as they're needed, and so is the "needs met" count
// (Tal, 2026-11-08). A fractal's page is the same without fractals of its
// own.

// Its spaces work as a Krew's do (Tal, 2026-11-09: "i really like how the
// krew setup now works"): Konnect turns one on, a tile at the top scrolls
// to it, and each is a section of its own, in the order its owner arranged
// in Edit. Only the projekt turns spaces on; a Komponent shows what it has.
const spaceSectionId = (slug: FtdSpace) => `projekt-space-${slug}`;

// The projekt home's chat is read-marked by its own view; nothing else
// here counts it.
const noop = () => undefined;

const messages = defineMessages({
  events: { id: 'freethedream.events.title', defaultMessage: 'Events' },
  albums: { id: 'freethedream.albums.title', defaultMessage: 'Albums' },
  kronikles: {
    id: 'freethedream.kronikles.title',
    defaultMessage: 'Kronikles',
  },
  edit: { id: 'freethedream.edit', defaultMessage: 'Edit' },
  remove: { id: 'freethedream.remove', defaultMessage: 'Remove' },
  removeTitle: {
    id: 'freethedream.remove_project.title',
    defaultMessage: 'Remove {title}?',
  },
  merge: { id: 'freethedream.merge', defaultMessage: 'Merge into…' },
  mergeTitle: {
    id: 'freethedream.merge.title',
    defaultMessage: 'Merge {title} into…',
  },
  mergeBody: {
    id: 'freethedream.merge.body',
    defaultMessage:
      'Its checklist, elements, people and talk move across, and {title} goes. The one you choose keeps its own name.',
  },
  mergeConfirm: { id: 'freethedream.merge.confirm', defaultMessage: 'Merge' },
  mergeChoose: {
    id: 'freethedream.merge.choose',
    defaultMessage: 'Choose a Komponent',
  },
  removeBody: {
    id: 'freethedream.remove_project.body',
    defaultMessage: 'It goes for everyone, with everything in it.',
  },
  done: { id: 'freethedream.done', defaultMessage: 'Done' },
  joinRoot: {
    id: 'freethedream.join_root',
    defaultMessage: 'Join {title} to take part',
  },
  takeOver: { id: 'freethedream.take_over', defaultMessage: 'Take this over' },
  joinGang: { id: 'freethedream.gang.join', defaultMessage: 'Join' },
  joinedGang: { id: 'freethedream.gang.joined', defaultMessage: 'Joined' },
  joinGangAria: {
    id: 'freethedream.gang.join_aria',
    defaultMessage: 'Join {title}, to hear about its talk and what is added',
  },
  leaveGangAria: {
    id: 'freethedream.gang.leave_aria',
    defaultMessage: 'You joined {title}. Press to leave it.',
  },
  joinGangHint: {
    id: 'freethedream.gang.join_hint',
    defaultMessage: 'Join to hear when people talk or add things here.',
  },
  joinedGangHint: {
    id: 'freethedream.gang.joined_hint',
    defaultMessage: 'You hear when people talk or add things here.',
  },
  kuestions: { id: 'freethedream.kuestions', defaultMessage: 'Kuestions' },
  schedule: { id: 'freethedream.schedule.title', defaultMessage: 'Schedule' },
  chat: { id: 'krew.detail.tile.chat', defaultMessage: 'Chat' },
  yours: { id: 'freethedream.nav.yours', defaultMessage: 'Yours' },
  addFractal: {
    id: 'freethedream.add_fractal',
    defaultMessage: '+ Add an element',
  },
  addGroup: {
    id: 'freethedream.coalesce_gang',
    defaultMessage: '+ Add a Komponent',
  },
  upForGrabs: {
    id: 'freethedream.up_for_grabs',
    defaultMessage:
      'Nobody is running this now. Anyone in the projekt can take it over.',
  },
});

type Composer = 'section' | 'edit' | null;

// One route for both views, so switching tabs keeps the loaded project.
export const ProjectPage: React.FC = () => {
  const { id } = useParams<{ id: string }>();
  const { data: project, failed, set } = useLoaded(id, () => apiFtdProject(id));
  useNamedLink(id, project?.slug);

  if (!project) return <Loading failed={failed} />;
  return <ProjectView key={project.id} project={project} onChange={set} />;
};

const ProjectView: React.FC<{
  project: FtdProject;
  onChange: (p: FtdProject) => void;
}> = ({ project, onChange }) => {
  const intl = useIntl();
  const history = useHistory();
  const [composer, setComposer] = useState<Composer>(null);

  const refresh = useCallback(() => {
    void act(apiFtdProject(project.id).then(onChange));
  }, [project.id, onChange]);

  const close = useCallback(() => {
    setComposer(null);
  }, []);
  const openSection = useCallback(() => {
    setComposer('section');
  }, []);
  const openEdit = useCallback(() => {
    setComposer('edit');
  }, []);

  // Opening a project or section is looking at its talk: nothing in it is
  // new to you after that.
  const isMember = project.membership === 'member';
  // What's yours in a projekt, beside its sections.
  const yours = project.top && !!project.mine;
  const frameKuestions = useCallback(
    (row: React.ReactNode, title: React.ReactNode) => (
      <Section title={title}>{row}</Section>
    ),
    [],
  );
  useEffect(() => {
    if (isMember) void act(apiFtdSeen(project.id));
  }, [isMember, project.id]);

  // Edit is on the Ж menu, owner only (docs/design.md: no inline Edit).
  useRegisterPageAction(
    {
      key: 'edit',
      label: intl.formatMessage(messages.edit),
      icon: EditIcon,
      iconId: 'edit',
    },
    openEdit,
    project.can.edit && composer === null,
  );

  // Remove, for a Komponent or fractal, on the Ж menu beside Edit (Tal,
  // 2026-10-31). The server still refuses while others have things in it.
  const [confirmRemove, setConfirmRemove] = useState(false);
  const askRemove = useCallback(() => {
    setConfirmRemove(true);
  }, []);
  const cancelRemove = useCallback(() => {
    setConfirmRemove(false);
  }, []);
  const removeParent = project.ancestors[project.ancestors.length - 1];
  const handleRemove = useCallback(() => {
    setConfirmRemove(false);
    void act(
      apiFtdRemoveProject(project.id).then(() => {
        if (removeParent) history.push(projectPath(removeParent));
      }),
    );
  }, [project.id, removeParent, history]);
  useRegisterPageAction(
    {
      key: 'remove',
      label: intl.formatMessage(messages.remove),
      icon: DeleteIcon,
      iconId: 'delete',
    },
    askRemove,
    !project.top && project.can.remove && composer === null,
  );

  // Merge, for a Komponent, beside Remove (Kommons "Editable names of
  // Komponents", Tal, 2026-12-10): into another of the projekt's, which
  // takes everything in it.
  const otherKomponents = project.all_parts.filter(
    (p) => p.depth === 1 && p.id !== project.id,
  );
  const [mergeInto, setMergeInto] = useState<string | null>(null);
  const askMerge = useCallback(() => {
    setMergeInto('');
  }, []);
  const cancelMerge = useCallback(() => {
    setMergeInto(null);
  }, []);
  const handleMergeChoice = useCallback(
    (e: React.ChangeEvent<HTMLSelectElement>) => {
      setMergeInto(e.target.value);
    },
    [],
  );
  const handleMerge = useCallback(() => {
    if (!mergeInto) return;
    setMergeInto(null);
    void act(
      apiFtdMergeProject(project.id, mergeInto).then((other) => {
        history.push(projectPath(other));
        return undefined;
      }),
    );
  }, [project.id, mergeInto, history]);
  useRegisterPageAction(
    {
      key: 'merge',
      label: intl.formatMessage(messages.merge),
      icon: MergeIcon,
      iconId: 'merge',
    },
    askMerge,
    project.level === 'gang' &&
      project.can.edit &&
      otherKomponents.length > 0 &&
      composer === null,
  );

  // Joining a Komponent is how you hear about it (Tal, 2026-10-30: "the
  // UX for joining should be simple and intuitive"): one pill at the top,
  // Join, then Joined, which leaves again.
  const handleGang = useCallback(() => {
    void act(
      apiFtdProjectAction(
        project.id,
        project.in_gang ? 'leave_gang' : 'join_gang',
      ).then(onChange),
    );
  }, [project.id, project.in_gang, onChange]);

  const handleTakeOver = useCallback(() => {
    void act(apiFtdProjectAction(project.id, 'take_over').then(onChange));
  }, [project.id, onChange]);

  const handleSaved = useCallback(
    (saved: FtdProject) => {
      // A new gang shows up here, among the others: you stay put, ready to
      // coalesce the next one.
      setComposer(null);
      if (saved.id === project.id) onChange(saved);
      else refresh();
    },
    [project.id, onChange, refresh],
  );

  const member = project.membership === 'member';

  // The gangs you have a hand in come first, tagged with any talk you
  // haven't seen in them.
  const mineById = new Map(project.mine?.groups.map((g) => [g.id, g]));
  const groups = [
    ...project.sections.filter((g) => mineById.has(g.id)),
    ...project.sections.filter((g) => !mineById.has(g.id)),
  ].map((g) => mineById.get(g.id) ?? g);
  const cover = project.cover?.url ?? project.event?.image_url;
  // The space badge goes one layer up: a gang's to the projekt, a
  // fractal's to its gang, and a projekt's to the Krew it lives in (Tal,
  // 2026-10-30).
  const parent = project.ancestors[project.ancestors.length - 1];
  const partOfHomes: PartOfHome[] = project.top
    ? project.krew
      ? [
          {
            slug: 'krew',
            id: project.krew.id,
            title: project.krew.name,
            url: `/hub/krew/${project.krew.slug}`,
          },
        ]
      : []
    : parent
      ? [
          {
            slug: 'freethedream',
            id: parent.id,
            title: parent.title,
            url: projectPath(parent),
          },
        ]
      : [];
  const krew = project.krew;
  useSpaceBack(
    parent
      ? { href: projectPath(parent), label: parent.title }
      : krew
        ? { href: `/hub/krew/${krew.slug}`, label: krew.name }
        : null,
  );
  const canAddInside = project.level !== 'fractal' && project.can.add;
  const pickElement = useCallback((spoke: Spoke) => {
    scrollToSection(fractalSectionId(spoke.id));
  }, []);

  // Konnect → a space turns it on and goes to its section, New and Add
  // existing first.
  const [scrollTarget, setScrollTarget] = useState<string | null>(null);
  const turnOnSpace = useCallback(
    async (slug: string) => {
      // Konnect → Kuddle makes its own Kuddle, or goes to it, on a
      // Komponent's page too (docs/spaces/huddle.md, A space's own Kuddle).
      if (slug === 'huddle') {
        await apiSpaceKuddle({ project_id: project.id });
        onChange(await apiFtdProject(project.id));
        setScrollTarget('projekt-kuddle');
        return;
      }
      onChange(await apiFtdTurnOnSpace(project.id, slug));
      setScrollTarget(spaceSectionId(slug as FtdSpace));
    },
    [project.id, onChange],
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
  }, [scrollTarget, project]);
  const spaceLabel = (slug: FtdSpace) =>
    intl.formatMessage(
      slug === 'kalendar'
        ? messages.events
        : slug === 'schedule'
          ? messages.schedule
          : slug === 'albutts'
            ? messages.albums
            : slug === 'kronikles'
              ? messages.kronikles
              : slug === 'nudges'
                ? messages.chat
                : messages.kuestions,
    );
  // Kuestions and its chat are the projekt's own, not a Komponent's.
  const spaces = project.spaces.filter(
    (slug) => (slug !== 'kuestions' && slug !== 'nudges') || project.top,
  );
  const hasSpace = (slug: FtdSpace) => spaces.includes(slug);

  // Its chat, in place of Talk (Tal, 2026-11-09): the projekt's own Nudges
  // group chat, read and written here as a Krew's is on its page.
  const chatOn = hasSpace('nudges') && isMember;
  const [chat, setChat] = useState<string | null>(null);
  useEffect(() => {
    setChat(null);
    if (!chatOn) return undefined;
    let cancelled = false;
    apiFtdChat(project.id)
      .then((next) => {
        if (!cancelled) setChat(next.conversation_id);
        return undefined;
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [chatOn, project.id]);

  // What it's Konnected to, as small squares under its title (Tal,
  // 2026-11-26: "under the title and description, as smaller soft edged
  // squares with the icon of the konnected space"): a square for each space
  // it has, scrolling to its section, then what it's Konnected to, then
  // Konnect. It replaced the Spaces tiles at the foot of the page. Its
  // spaces' records show in their sections, a Kuddle as a call frame, and a
  // projekt lives in its Krew.
  const konnectedSlugs = ['huddle', 'albutts', 'kronikles', ...spaces];
  const konnectedExclude = [
    ...project.events.map((e) => ({ slug: 'kalendar', id: e.id })),
    ...(project.top && project.krew
      ? [{ slug: 'krew', id: project.krew.id }]
      : []),
  ];
  const konnected = (
    <AttachmentSection
      korner='freethedream'
      recordId={project.id}
      canManage={project.can.edit}
      canKonnect={project.can.konnect}
      leading={spaces.map((slug) => (
        <JumpSquare
          key={slug}
          slug={slug}
          target={spaceSectionId(slug)}
          label={spaceLabel(slug)}
          material={slug === 'schedule' ? 'hourglass' : undefined}
        />
      ))}
      excludeSlugs={konnectedSlugs}
      exclude={konnectedExclude}
      onTurnOnSpace={isMember ? turnOnSpace : undefined}
      turnOnSlugs={
        project.top && project.can.konnect
          ? [...FTD_SPACES, 'huddle']
          : ['huddle']
      }
      squares
    />
  );

  const goRoot = useCallback(() => {
    history.push(projectPath(project.root));
  }, [history, project.root]);

  const actions = (
    <KornerActionBar className='freethedream-owner-actions'>
      {!project.top && project.membership === 'none' && (
        <KornerPill
          variant='primary'
          label={intl.formatMessage(messages.joinRoot, {
            title: project.root.title,
          })}
          onClick={goRoot}
        />
      )}
      {project.can.take_over && (
        <KornerPill
          variant='primary'
          label={intl.formatMessage(messages.takeOver)}
          onClick={handleTakeOver}
        />
      )}
    </KornerActionBar>
  );

  const gangBar =
    project.level === 'gang' && (project.can.join_gang || project.in_gang) ? (
      <div className='freethedream-join-gang'>
        <KornerPill
          variant={project.in_gang ? 'default' : 'primary'}
          active={project.in_gang}
          label={intl.formatMessage(
            project.in_gang ? messages.joinedGang : messages.joinGang,
          )}
          ariaLabel={intl.formatMessage(
            project.in_gang ? messages.leaveGangAria : messages.joinGangAria,
            { title: project.title },
          )}
          onClick={handleGang}
        />
        <GangInvite project={project} />
        <span className='freethedream__quiet'>
          {intl.formatMessage(
            project.in_gang ? messages.joinedGangHint : messages.joinGangHint,
          )}
        </span>
      </div>
    ) : null;

  // Under an emergence's title: what it's about, then when and where on
  // one quiet line. Nobody leads a gang, so a gang shows no owner.
  const when = project.event ? eventWhen(intl, project.event) : null;
  const mapHref = project.event ? eventMapHref(project.event) : null;
  const meta = (
    <KornerMeta
      items={
        project.top
          ? [
              when && `${when.date}, ${when.time}`,
              project.event?.location_name &&
                (mapHref ? (
                  <Link key='where' to={mapHref}>
                    {project.event.location_name}
                  </Link>
                ) : (
                  project.event.location_name
                )),
              project.done && intl.formatMessage(messages.done),
            ]
          : [project.done && intl.formatMessage(messages.done)]
      }
    />
  );

  const page = (
    <KornerDetail
      className='freethedream-detail freethedream-detail--wide'
      hero={
        project.top && cover ? (
          <div
            className='freethedream-detail__cover'
            style={{ backgroundImage: `url(${cover})` }}
          />
        ) : null
      }
      title={project.title}
      // The header is a Krew's (2026-12-22): what it's part of (its Krew,
      // or for a Komponent the projekt it's in), its description, then
      // who's in it. A projekt has its own korner since 2026-12-12, so the
      // way to its Krew is here, not the badge.
      partOf={<PartOf homes={partOfHomes} />}
      description={
        project.description && <LinkifiedText text={project.description} />
      }
      faces={
        <>
          {/* Who's in it, at a glance (Tal, 2026-11-10); a projekt's
              Krew on its dashboard (2026-11-30). */}
          <PeopleRow
            people={
              project.top
                ? project.members
                : project.crew.map((row) => row.account)
            }
            total={project.top ? project.members_count : undefined}
          />
        </>
      }
      meta={meta}
      konnected={konnected}
      actions={gangBar}
    >
      <>
        {/* The wheel first (Tal, 2026-11-26): a projekt's Komponents,
            the ones you have a hand in first, or a Komponent's elements.
            A projekt's dashboard scrolls down from it (2026-12-01). */}
        {project.top && groups.length > 0 && (
          <Wheel title={project.title} spokes={groups} />
        )}
        {project.top && canAddInside && (
          <div className='freethedream-wheel-add'>
            <button
              type='button'
              className='freethedream__button freethedream__button--quiet'
              onClick={openSection}
            >
              {intl.formatMessage(messages.addGroup)}
            </button>
          </div>
        )}
        {/* A projekt's Activity straight under its wheel, the first thing
            below it (Kommons "Activity Section", 2026-12-10), not one of
            the sections its owner arranges. */}
        {project.top && (
          <Updates
            updates={project.updates}
            hereId={project.id}
            rootId={project.root.id}
          />
        )}
        {project.level === 'gang' && project.fractals.length > 0 && (
          <Wheel
            title={project.title}
            spokes={project.fractals}
            onPick={pickElement}
          />
        )}
        {/* Its threshold: what it needs before it begins (Tomas's
            proposal "Threshold Meter", 2026-11-17). */}
        {project.top && project.threshold && (
          <ThresholdMeter threshold={project.threshold} />
        )}
        {project.source_idea && (
          <div className='freethedream-intro'>
            <p className='freethedream__quiet'>
              <FormattedMessage
                id='freethedream.from_idea'
                defaultMessage='Started from the idea {idea}'
                values={{
                  idea: (
                    <Link to={itemPath(project.source_idea)}>
                      {project.source_idea.title}
                    </Link>
                  ),
                }}
              />
            </p>
          </div>
        )}
        {project.up_for_grabs && member && (
          <p className='freethedream__quiet'>
            {intl.formatMessage(messages.upForGrabs)}
          </p>
        )}

        {/* A Komponent's checklist first: what it needs doing and
            bringing (Tal, 2026-11-10). */}
        {!project.top && <Checklist project={project} onChange={refresh} />}

        {/* A Komponent's elements under its checklist, each a checklist
            of its own on this page, not a page of its own (Kommons
            "Fractals", 2026-11-22; elements since 2026-11-26). */}
        {project.level === 'gang' && (
          <Fractals
            project={project}
            onChange={refresh}
            addLabel={intl.formatMessage(messages.addFractal)}
            onAdd={canAddInside ? openSection : undefined}
          />
        )}

        {/* A projekt spreads across a wide screen (Kommons "Wide screen",
            Tal, 2026-12-11): its sections in the main column and what's
            yours in it beside them, under it on a phone. It had a sidebar
            of pages instead (2026-11-30 to 12-11). A Komponent is one
            column, as a Krew's page is. */}
        <div
          className={
            yours
              ? 'freethedream-layout'
              : 'freethedream-layout freethedream-layout--single'
          }
        >
          <div className='freethedream-layout__main'>
            {/* Its own Kuddle, a call frame at the top of the work (Tal,
                2026-10-30: "konnecting a huddle should put a frame into the
                space"). */}
            {project.kuddle_id && (
              <div id='projekt-kuddle'>
                <KuddleFrame
                  roomId={project.kuddle_id}
                  notesFor={{
                    slug: 'freethedream',
                    id: project.id,
                    krewId: project.krew?.id ?? null,
                  }}
                />
              </div>
            )}
            {/* Each space it has as its own section, then its Activity, in
                the order its owner arranged in Edit. A Komponent keeps its
                events here, with + for one of its own. */}
            {arrangeSections(project.section_order, [
              [
                'kalendar',
                (hasSpace('kalendar') || !project.top) && (
                  <Fragment key='kalendar'>
                    <ProjectEvents
                      id={spaceSectionId('kalendar')}
                      project={project}
                      refresh={refresh}
                    />
                    {/* A Komponent's events' schedules, kept here by anyone
                        in the projekt and shown on each event (Tal,
                        2026-11-18); a projekt's are its Schedule section. */}
                    {!project.top && <ProjectSchedules project={project} />}
                  </Fragment>
                ),
              ],
              [
                'schedule',
                // Turned on from Konnect, a Kalendar tool (Kommons
                // "Schedule", Tal, 2026-12-11).
                project.top && hasSpace('schedule') && (
                  <div key='schedule' id={spaceSectionId('schedule')}>
                    <ProjectSchedules project={project} always />
                  </div>
                ),
              ],
              [
                'albutts',
                hasSpace('albutts') && (
                  <SpaceShelf
                    key='albutts'
                    id={spaceSectionId('albutts')}
                    homeSlug='freethedream'
                    homeId={project.id}
                    korner='albutts'
                    title={intl.formatMessage(messages.albums)}
                    canAdd={project.can.konnect}
                  />
                ),
              ],
              [
                'kronikles',
                hasSpace('kronikles') && (
                  <SpaceShelf
                    key='kronikles'
                    id={spaceSectionId('kronikles')}
                    homeSlug='freethedream'
                    homeId={project.id}
                    korner='kronikles'
                    title={intl.formatMessage(messages.kronikles)}
                    canAdd={project.can.konnect}
                  />
                ),
              ],
              [
                'kuestions',
                hasSpace('kuestions') && (
                  <div key='kuestions' id={spaceSectionId('kuestions')}>
                    <HomeKuestions
                      home={{ kind: 'projekt', id: project.id }}
                      canAsk={isMember}
                      frame={frameKuestions}
                    />
                  </div>
                ),
              ],
              [
                'nudges',
                chat && (
                  <div key='nudges' id={spaceSectionId('nudges')}>
                    {/* The chat itself, read and written here, as on a
                        Krew's page (Kommons "Recent Messages", 2026-12-11). */}
                    <KrewChat conversationId={chat} onRead={noop} />
                  </div>
                ),
              ],
              [
                'updates',
                !project.top && (
                  <Updates
                    key='updates'
                    updates={project.updates}
                    hereId={project.id}
                    rootId={project.root.id}
                  />
                ),
              ],
            ])}
            {/* A Konnected record with something to show (a Place's map)
                keeps a section of its own (Tal, 2026-11-09); its square is
                under the title with the rest. */}
            <AttachmentSection
              korner='freethedream'
              recordId={project.id}
              excludeSlugs={konnectedSlugs}
              exclude={konnectedExclude}
              cardsOnly
            />
            {actions}
          </div>
          {yours && (
            <aside className='freethedream-layout__aside'>
              <h3 className='korner-section-heading'>
                {intl.formatMessage(messages.yours)}
              </h3>
              <Yours project={project} />
            </aside>
          )}
        </div>
      </>

      {composer === 'section' && (
        <ProjectComposer
          parent={project}
          onCancel={close}
          onSaved={handleSaved}
        />
      )}
      {composer === 'edit' && (
        <ProjectComposer
          editing={project}
          onCancel={close}
          onSaved={handleSaved}
        />
      )}
      {mergeInto !== null && (
        <ConfirmDialog
          title={intl.formatMessage(messages.mergeTitle, {
            title: project.title,
          })}
          message={
            <>
              {intl.formatMessage(messages.mergeBody, {
                title: project.title,
              })}
              <select
                className='freethedream__input'
                value={mergeInto}
                onChange={handleMergeChoice}
                aria-label={intl.formatMessage(messages.mergeChoose)}
              >
                <option value=''>
                  {intl.formatMessage(messages.mergeChoose)}
                </option>
                {otherKomponents.map((p) => (
                  <option key={p.id} value={p.id}>
                    {p.title}
                  </option>
                ))}
              </select>
            </>
          }
          confirmLabel={intl.formatMessage(messages.mergeConfirm)}
          onConfirm={handleMerge}
          onCancel={cancelMerge}
        />
      )}
      {confirmRemove && (
        <ConfirmDialog
          title={intl.formatMessage(messages.removeTitle, {
            title: project.title,
          })}
          message={intl.formatMessage(messages.removeBody)}
          confirmLabel={intl.formatMessage(messages.remove)}
          destructive
          onConfirm={handleRemove}
          onCancel={cancelRemove}
        />
      )}
    </KornerDetail>
  );

  return page;
};
