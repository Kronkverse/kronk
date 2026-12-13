import { useCallback, useEffect, useRef, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import AlternateEmailIcon from '@/material-icons/400-24px/alternate_email.svg?react';
import CheckIcon from '@/material-icons/400-24px/check.svg?react';
import ChevronRightIcon from '@/material-icons/400-24px/chevron_right.svg?react';
import ExpandMoreIcon from '@/material-icons/400-24px/expand_more.svg?react';
import LinkIcon from '@/material-icons/400-24px/link.svg?react';
import PersonIcon from '@/material-icons/400-24px/person.svg?react';
import type { AudiencePeople } from 'mastodon/components/audience_people_panel';
import { AudiencePeoplePanel } from 'mastodon/components/audience_people_panel';
import { Icon } from 'mastodon/components/icon';
import type { MarkKind } from 'mastodon/components/scope_mark';
import { ScopeMark } from 'mastodon/components/scope_mark';

// ReachDropdown — the "who can see this?" control as a compact dropdown that
// sits in the composer header (where a post's audience shows in the feed). Same
// ring-mark glyphs + vocabulary as the feed scope: Me / Mates / Orbit /
// Kronkverse. Pure controlled input (value / onChange).
//
// Krew is an ORTHOGONAL, additive audience axis (not a reach tier — see
// docs/decisions.md). When a call site passes `krews` +
// `onToggleKrew`, the menu grows a "Krews ›" row that flies out into a
// multi-select submenu; ticking krews does NOT change the reach tier, it adds
// their members on top. Call sites that don't support krew just omit those
// props and get a plain reach picker.
//
// With Krews, the menu is five tick boxes (Tal, 2026-12-08): Me, Mates,
// Orbit, Kronkverse and Krews, each ticked on its own, so unticking all
// but Krews makes it for the Krew alone. The tier saved is the widest one
// ticked, or `self_only` with none (you always see your own); the boxes
// are kept here while the menu is in use, and start from the tier.
//
// "Same as <record>" (docs/design.md, Konnect; decisions.md, 2026-10-25):
// a composer whose Konnect row holds a record it can follow passes
// `sameAs` (from `useSameAs`) and the menu opens on one row per such
// record, naming its audience. While one is chosen the button says "Same
// as <title>"; the tier and Krews below show what it copied, and choosing
// any of them turns it off (the call site's `onChange` / `onToggleKrew`).

export type ReachValue = 'self_only' | 'mates' | 'orbit' | 'public';

export interface SameAsOption {
  key: string;
  // The record's title, and its audience in words ("Growers and Climbers").
  title: string;
  audience: string;
  selected: boolean;
}

// The narrowest rung said another way. On a Mate's profile the composer's
// `self_only` is "Only on <name>'s profile" (docs/spaces/profile.md, Posts
// from Mates), drawn with a person, not the Just me mark.
export interface SelfRung {
  label: string;
  hint: string;
}

export interface KrewOption {
  id: string;
  name: string;
  hint?: string;
  // Listed in Discover (not invite-only).
  listed?: boolean;
}

const messages = defineMessages({
  aria: { id: 'reach.aria', defaultMessage: 'Who can see this?' },
  me: { id: 'reach.me', defaultMessage: 'Me' },
  mates: { id: 'reach.mates', defaultMessage: 'Mates' },
  orbit: { id: 'reach.orbit', defaultMessage: 'Orbit' },
  kronk: { id: 'reach.kronk', defaultMessage: 'Kronkverse' },
  meHint: { id: 'reach.me_hint', defaultMessage: 'Only you' },
  meQuietHint: {
    id: 'reach.me_quiet_hint',
    defaultMessage: 'On your profile, in no feed',
  },
  matesHint: {
    id: 'reach.mates_hint',
    defaultMessage: 'People who mate you back',
  },
  orbitHint: {
    id: 'reach.orbit_hint',
    defaultMessage: 'Your mates, and theirs',
  },
  kronkHint: { id: 'reach.kronk_hint', defaultMessage: 'Everyone on Kronk' },
  peopleRow: { id: 'reach.people.row', defaultMessage: 'People' },
  peopleRowHint: {
    id: 'reach.people.row_hint',
    defaultMessage: 'Add or remove who sees this',
  },
  krewsRow: { id: 'reach.krews.row', defaultMessage: 'Krews' },
  krewsRowHint: {
    id: 'reach.krews.row_hint',
    defaultMessage: 'Their members see it, whatever else is ticked',
  },
  krewsTitle: { id: 'reach.krews.title', defaultMessage: 'Add krews' },
  krewsEmpty: { id: 'reach.krews.empty', defaultMessage: 'No krews yet.' },
  krewsSubHint: {
    id: 'reach.krews.sub_hint',
    defaultMessage:
      'Members of these krews see the post even if your reach wouldn’t include them.',
  },
  sameAs: { id: 'reach.same_as', defaultMessage: 'Same as {title}' },
  krewCount: {
    id: 'reach.krews.count',
    defaultMessage: '· {count, plural, one {# krew} other {# krews}}',
  },
  krewsOnly: {
    id: 'reach.krews.only',
    defaultMessage: '{count, plural, one {# krew} other {# krews}} only',
  },
});

interface Meta {
  mark: MarkKind;
  labelId: keyof typeof messages;
  hintId: keyof typeof messages;
}

const REACH_META: Record<ReachValue, Meta> = {
  self_only: { mark: 'self', labelId: 'me', hintId: 'meHint' },
  mates: { mark: 'mates', labelId: 'mates', hintId: 'matesHint' },
  orbit: { mark: 'orbit', labelId: 'orbit', hintId: 'orbitHint' },
  public: { mark: 'kronk', labelId: 'kronk', hintId: 'kronkHint' },
};

// Narrow -> wide.
const ORDER: readonly ReachValue[] = ['self_only', 'mates', 'orbit', 'public'];

// Shared with sibling reach controls (e.g. ReachBoxes) so every picker speaks
// the same vocabulary + glyphs. Re-exports the internal metadata rather than
// duplicating it (a second copy would drift, and defineMessages would flag the
// duplicated ids).
export const REACH_ORDER = ORDER;
export { messages as reachMessages, REACH_META };

interface Props {
  value: ReachValue;
  onChange: (value: ReachValue) => void;
  disabled?: boolean;
  // Rungs to drop from the menu — e.g. Moments hides `self_only`
  // because a Moment is an ephemeral piece of social sharing; an
  // audience-of-one there is a private journal, not the feature (spec:
  // docs/spaces/moments.md § Reach). Defaults to no filtering.
  hide?: readonly ReachValue[];
  // Additive krew axis (optional). Provide both to grow the "Krews ›"
  // submenu; `krews` is the viewer's selectable krews, `selectedKrewIds` the
  // current picks, `onToggleKrew` adds/removes one. Krew selection is
  // independent of `value` — it does not change the reach tier.
  krews?: readonly KrewOption[];
  selectedKrewIds?: readonly string[];
  onToggleKrew?: (id: string) => void;
  // Single-krew korners (e.g. Moments, whose model holds one `krew_id`) render
  // the submenu as a radio list — picking one clears the rest. Multi-select by
  // default; the call site still enforces the constraint in `onToggleKrew`.
  krewSingleSelect?: boolean;
  // Per-post audience "people layer" (docs/spaces/feed.md (Per-post audience)).
  // Provide `people` + `onPeopleChange` to grow an "@ People ›" row (under
  // Krews) that flies out into the standard panel (AudiencePeoplePanel):
  // search, then let each person In or keep them Out. The row hides itself
  // on Kronkverse (a public post can't be restricted) and while the audience
  // follows another record. Omit both where a korner can't store people.
  people?: AudiencePeople;
  onPeopleChange?: (people: AudiencePeople) => void;
  // A korner whose people work differently (an album's, add-only) passes
  // its own panel instead, with `peopleCount` to badge the row.
  peopleSlot?: React.ReactNode;
  peopleCount?: number;
  // "Same as <record>" rows over the tiers, and what choosing one does.
  sameAs?: readonly SameAsOption[];
  onSameAs?: (key: string) => void;
  // Says the `self_only` rung another way (see SelfRung).
  selfRung?: SelfRung;
  // Me is quiet, not hidden (decisions.md, 2026-12-13): on your profile,
  // in no feed. Where nothing reaches a feed anyway (a Kuestion answer),
  // Me is only you: say so with `privateMe`.
  privateMe?: boolean;
}

const RungMark: React.FC<{
  option: ReachValue;
  selfRung?: SelfRung;
  size: number;
  className: string;
}> = ({ option, selfRung, size, className }) =>
  option === 'self_only' && selfRung ? (
    <Icon id='person' icon={PersonIcon} className='reach-dropdown__at-mark' />
  ) : (
    <ScopeMark
      kind={REACH_META[option].mark}
      size={size}
      className={className}
    />
  );

const SameAsMenuItem: React.FC<{
  option: SameAsOption;
  onSelect: (key: string) => void;
}> = ({ option, onSelect }) => {
  const intl = useIntl();
  const handleClick = useCallback(() => {
    onSelect(option.key);
  }, [onSelect, option.key]);

  return (
    <button
      type='button'
      role='option'
      aria-selected={option.selected}
      onClick={handleClick}
      className={`reach-dropdown__item reach-dropdown__same${option.selected ? ' reach-dropdown__item--selected' : ''}`}
    >
      <span className='reach-dropdown__same-mark' aria-hidden='true'>
        <Icon id='link' icon={LinkIcon} />
      </span>
      <span className='reach-dropdown__item-text'>
        <span className='reach-dropdown__item-label'>
          {intl.formatMessage(messages.sameAs, { title: option.title })}
        </span>
        <span className='reach-dropdown__item-hint'>{option.audience}</span>
      </span>
      <Icon id='' icon={CheckIcon} className='reach-dropdown__item-tick' />
    </button>
  );
};

const ReachMenuItem: React.FC<{
  option: ReachValue;
  selected: boolean;
  label: string;
  hint: string;
  selfRung?: SelfRung;
  // A tick box (with Krews) rather than one choice of four.
  box?: boolean;
  onSelect: (value: ReachValue) => void;
}> = ({ option, selected, label, hint, selfRung, box, onSelect }) => {
  const handleClick = useCallback(() => {
    onSelect(option);
  }, [onSelect, option]);

  return (
    <button
      type='button'
      role='option'
      aria-selected={selected}
      onClick={handleClick}
      className={`reach-dropdown__item${selected ? ' reach-dropdown__item--selected' : ''}`}
    >
      <RungMark
        option={option}
        selfRung={selfRung}
        size={24}
        className='reach-dropdown__item-mark'
      />
      <span className='reach-dropdown__item-text'>
        <span className='reach-dropdown__item-label'>{label}</span>
        <span className='reach-dropdown__item-hint'>{hint}</span>
      </span>
      {box ? (
        <TickBox checked={selected} />
      ) : (
        <Icon id='' icon={CheckIcon} className='reach-dropdown__item-tick' />
      )}
    </button>
  );
};

const TickBox: React.FC<{ checked: boolean }> = ({ checked }) => (
  <span
    className={`reach-dropdown__krew-box reach-dropdown__tick-box${checked ? ' reach-dropdown__tick-box--checked' : ''}`}
    aria-hidden='true'
  >
    <Icon id='' icon={CheckIcon} className='reach-dropdown__krew-check' />
  </span>
);

// The tier the ticked boxes mean: the widest, or `self_only` with none.
const widest = (ticked: ReadonlySet<ReachValue>): ReachValue =>
  [...ORDER].reverse().find((o) => ticked.has(o)) ?? 'self_only';

const KrewSubmenuItem: React.FC<{
  krew: KrewOption;
  checked: boolean;
  single: boolean;
  onToggle: (id: string) => void;
}> = ({ krew, checked, single, onToggle }) => {
  const handleClick = useCallback(() => {
    onToggle(krew.id);
  }, [onToggle, krew.id]);

  return (
    <button
      type='button'
      role={single ? 'menuitemradio' : 'menuitemcheckbox'}
      aria-checked={checked}
      onClick={handleClick}
      className={`reach-dropdown__krew${checked ? ' reach-dropdown__krew--checked' : ''}`}
    >
      <span
        className={`reach-dropdown__krew-box${single ? ' reach-dropdown__krew-box--radio' : ''}`}
      >
        <Icon id='' icon={CheckIcon} className='reach-dropdown__krew-check' />
      </span>
      <span className='reach-dropdown__item-text'>
        <span className='reach-dropdown__item-label'>{krew.name}</span>
        {krew.hint && (
          <span className='reach-dropdown__item-hint'>{krew.hint}</span>
        )}
      </span>
    </button>
  );
};

// The menu hangs from the button's right edge, and its Krews and People
// flyouts open to its left. Where the button sits near the left edge (the
// Moment viewer, on a phone) both ran off screen. Measured when it opens:
// the menu hangs from the left edge instead if it wouldn't fit, and the
// flyouts open on whichever side has room, or drop below their row when
// neither does. Widths match `.reach-dropdown__menu` and `__submenu`.
const MENU_WIDTH = 246;
const SUBMENU_WIDTH = 224;
const GAP = 8;

function placeMenu(wrap: HTMLElement | null): string {
  if (!wrap) return '';
  const button = wrap.getBoundingClientRect();
  const viewport = document.documentElement.clientWidth;
  const fromStart = button.right - MENU_WIDTH < GAP;
  const menuLeft = fromStart ? button.left : button.right - MENU_WIDTH;
  const classes = fromStart ? ['reach-dropdown__menu--start'] : [];

  if (menuLeft - GAP - SUBMENU_WIDTH < GAP) {
    classes.push(
      menuLeft + MENU_WIDTH + GAP + SUBMENU_WIDTH <= viewport - GAP
        ? 'reach-dropdown__menu--sub-after'
        : 'reach-dropdown__menu--sub-below',
    );
  }

  return classes.join(' ');
}

export const ReachDropdown: React.FC<Props> = ({
  value,
  onChange,
  disabled = false,
  hide,
  krews,
  selectedKrewIds,
  onToggleKrew,
  krewSingleSelect = false,
  people,
  onPeopleChange,
  peopleSlot,
  peopleCount,
  sameAs,
  onSameAs,
  selfRung,
  privateMe = false,
}) => {
  const hideSet = new Set<ReachValue>(hide ?? []);
  const visibleOrder = ORDER.filter((o) => !hideSet.has(o));
  const meHidden = hideSet.has('self_only');
  const intl = useIntl();
  const [open, setOpen] = useState(false);
  const [subOpen, setSubOpen] = useState(false);
  const [peopleOpen, setPeopleOpen] = useState(false);
  const wrapRef = useRef<HTMLDivElement>(null);
  const [placement, setPlacement] = useState('');
  const rungLabel = (option: ReachValue) =>
    option === 'self_only' && selfRung
      ? selfRung.label
      : intl.formatMessage(messages[REACH_META[option].labelId]);
  const rungHint = (option: ReachValue) =>
    option === 'self_only' && selfRung
      ? selfRung.hint
      : intl.formatMessage(
          option === 'self_only' && !privateMe
            ? messages.meQuietHint
            : messages[REACH_META[option].hintId],
        );

  const krewEnabled = krews !== undefined && onToggleKrew !== undefined;
  const selectedKrews = selectedKrewIds ?? [];

  // The tick boxes (with Krews), from the tier until changed here; a tier
  // set from outside (Same as, a reset) starts them again.
  const [ticked, setTicked] = useState<ReadonlySet<ReachValue>>(
    () => new Set([value]),
  );
  const [seenValue, setSeenValue] = useState(value);
  if (value !== seenValue) {
    setSeenValue(value);
    if (widest(ticked) !== value) setTicked(new Set([value]));
  }
  const krewsOnly =
    krewEnabled &&
    selectedKrews.length > 0 &&
    !ORDER.some((o) => ticked.has(o));

  const sameAsOptions = onSameAs ? (sameAs ?? []) : [];
  const leading = sameAsOptions.find((o) => o.selected);

  const standardPeople =
    people !== undefined &&
    onPeopleChange !== undefined &&
    value !== 'public' &&
    !leading;
  const peopleEnabled = peopleSlot !== undefined || standardPeople;
  const peopleBadge =
    peopleCount ??
    (standardPeople ? people.added.length + people.removed.length : 0);

  // Close on outside click / Escape while open.
  useEffect(() => {
    if (!open) return undefined;
    const onDoc = (e: MouseEvent) => {
      if (wrapRef.current && !wrapRef.current.contains(e.target as Node)) {
        setOpen(false);
      }
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false);
    };
    document.addEventListener('mousedown', onDoc);
    document.addEventListener('keydown', onKey);
    return () => {
      document.removeEventListener('mousedown', onDoc);
      document.removeEventListener('keydown', onKey);
    };
  }, [open]);

  // Collapse the submenu whenever the menu closes.
  useEffect(() => {
    if (!open) {
      setSubOpen(false);
      setPeopleOpen(false);
    }
  }, [open]);

  const toggle = useCallback(() => {
    if (disabled) return;
    if (!open) setPlacement(placeMenu(wrapRef.current));
    setOpen(!open);
  }, [disabled, open]);

  const handleSelect = useCallback(
    (v: ReachValue) => {
      if (krewEnabled) {
        const next = new Set(ticked);
        if (next.has(v)) next.delete(v);
        else next.add(v);
        // Where Me isn't offered (a Moment), one tier stays ticked.
        if (meHidden && widest(next) === 'self_only') return;
        setTicked(next);
        if (widest(next) !== value) onChange(widest(next));
        return;
      }
      onChange(v);
      // With People present the user may still want to add someone, so keep
      // the menu open; a plain reach picker closes on choice.
      if (!peopleEnabled) setOpen(false);
    },
    [onChange, krewEnabled, peopleEnabled, ticked, value, meHidden],
  );

  // The two submenus (Krews, People) are mutually exclusive — opening one
  // collapses the other, so only one flyout is ever on screen.
  const toggleSub = useCallback(() => {
    setSubOpen((s) => !s);
    setPeopleOpen(false);
  }, []);

  const openSub = useCallback(() => {
    setSubOpen(true);
    setPeopleOpen(false);
  }, []);

  const togglePeople = useCallback(() => {
    setPeopleOpen((s) => !s);
    setSubOpen(false);
  }, []);

  const openPeople = useCallback(() => {
    setPeopleOpen(true);
    setSubOpen(false);
  }, []);

  const handleSameAs = useCallback(
    (key: string) => {
      onSameAs?.(key);
      setOpen(false);
    },
    [onSameAs],
  );

  const handleToggleKrew = useCallback(
    (id: string) => {
      onToggleKrew?.(id);
    },
    [onToggleKrew],
  );

  return (
    <div className='reach-dropdown' ref={wrapRef}>
      <button
        type='button'
        className='reach-dropdown__button'
        aria-haspopup='listbox'
        aria-expanded={open}
        title={intl.formatMessage(messages.aria)}
        disabled={disabled}
        onClick={toggle}
      >
        {leading ? (
          <>
            <span className='reach-dropdown__same-mark reach-dropdown__same-mark--button'>
              <Icon id='link' icon={LinkIcon} />
            </span>
            <span className='reach-dropdown__button-label reach-dropdown__button-label--same'>
              {intl.formatMessage(messages.sameAs, { title: leading.title })}
            </span>
          </>
        ) : krewsOnly ? (
          <>
            <ScopeMark
              kind='krews'
              size={20}
              className='reach-dropdown__button-mark'
            />
            <span className='reach-dropdown__button-label'>
              {selectedKrews.length === 1
                ? (krews.find((k) => k.id === selectedKrews[0])?.name ??
                  intl.formatMessage(messages.krewsOnly, { count: 1 }))
                : intl.formatMessage(messages.krewsOnly, {
                    count: selectedKrews.length,
                  })}
            </span>
          </>
        ) : (
          <>
            <RungMark
              option={value}
              selfRung={selfRung}
              size={20}
              className='reach-dropdown__button-mark'
            />
            <span className='reach-dropdown__button-label'>
              {rungLabel(value)}
            </span>
          </>
        )}
        {!leading && !krewsOnly && krewEnabled && selectedKrews.length > 0 && (
          <span className='reach-dropdown__button-krewcount'>
            {intl.formatMessage(messages.krewCount, {
              count: selectedKrews.length,
            })}
          </span>
        )}
        <Icon id='' icon={ExpandMoreIcon} className='reach-dropdown__chevron' />
      </button>

      {open && (
        <div
          className={`reach-dropdown__menu ${placement}`}
          role='listbox'
          aria-multiselectable={krewEnabled || undefined}
        >
          {sameAsOptions.length > 0 && (
            <>
              {sameAsOptions.map((option) => (
                <SameAsMenuItem
                  key={option.key}
                  option={option}
                  onSelect={handleSameAs}
                />
              ))}
              <div className='reach-dropdown__divider' />
            </>
          )}
          {visibleOrder.map((option) => (
            <ReachMenuItem
              key={option}
              option={option}
              // While an audience follows another record, only its row is
              // ticked: the copied tier is what it follows, not a choice.
              selected={
                !leading &&
                (krewEnabled ? ticked.has(option) : option === value)
              }
              label={rungLabel(option)}
              hint={rungHint(option)}
              selfRung={selfRung}
              box={krewEnabled}
              onSelect={handleSelect}
            />
          ))}

          {krewEnabled && (
            <div className='reach-dropdown__sub-anchor'>
              <div className='reach-dropdown__divider' />
              <button
                type='button'
                className={`reach-dropdown__item reach-dropdown__krews-row${subOpen ? ' reach-dropdown__krews-row--open' : ''}`}
                aria-haspopup='menu'
                aria-expanded={subOpen}
                onClick={toggleSub}
                onMouseEnter={openSub}
              >
                <ScopeMark
                  kind='krews'
                  size={24}
                  className='reach-dropdown__item-mark'
                />
                <span className='reach-dropdown__item-text'>
                  <span className='reach-dropdown__item-label'>
                    {intl.formatMessage(messages.krewsRow)}
                  </span>
                  <span className='reach-dropdown__item-hint'>
                    {intl.formatMessage(messages.krewsRowHint)}
                  </span>
                </span>
                {selectedKrews.length > 0 && (
                  <span className='reach-dropdown__krew-count'>
                    {selectedKrews.length}
                  </span>
                )}
                <TickBox checked={selectedKrews.length > 0} />
                <Icon
                  id=''
                  icon={ChevronRightIcon}
                  className='reach-dropdown__caret'
                />
              </button>

              {subOpen && (
                <div className='reach-dropdown__submenu' role='menu'>
                  <div className='reach-dropdown__submenu-title'>
                    {intl.formatMessage(messages.krewsTitle)}
                  </div>
                  {krews.length === 0 ? (
                    <p className='reach-dropdown__submenu-empty'>
                      {intl.formatMessage(messages.krewsEmpty)}
                    </p>
                  ) : (
                    krews.map((krew) => (
                      <KrewSubmenuItem
                        key={krew.id}
                        krew={krew}
                        checked={selectedKrews.includes(krew.id)}
                        single={krewSingleSelect}
                        onToggle={handleToggleKrew}
                      />
                    ))
                  )}
                  {krews.length > 0 && (
                    <p className='reach-dropdown__submenu-hint'>
                      {intl.formatMessage(messages.krewsSubHint)}
                    </p>
                  )}
                </div>
              )}
            </div>
          )}

          {peopleEnabled && (
            <div className='reach-dropdown__sub-anchor'>
              <div className='reach-dropdown__divider' />
              <button
                type='button'
                className={`reach-dropdown__item reach-dropdown__krews-row${peopleOpen ? ' reach-dropdown__krews-row--open' : ''}`}
                aria-haspopup='menu'
                aria-expanded={peopleOpen}
                onClick={togglePeople}
                onMouseEnter={openPeople}
              >
                <Icon
                  id=''
                  icon={AlternateEmailIcon}
                  className='reach-dropdown__at-mark'
                />
                <span className='reach-dropdown__item-text'>
                  <span className='reach-dropdown__item-label'>
                    {intl.formatMessage(messages.peopleRow)}
                  </span>
                  <span className='reach-dropdown__item-hint'>
                    {intl.formatMessage(messages.peopleRowHint)}
                  </span>
                </span>
                {peopleBadge > 0 && (
                  <span className='reach-dropdown__krew-count'>
                    {peopleBadge}
                  </span>
                )}
                <Icon
                  id=''
                  icon={ChevronRightIcon}
                  className='reach-dropdown__caret'
                />
              </button>

              {peopleOpen && (
                <div className='reach-dropdown__submenu' role='menu'>
                  {peopleSlot ??
                    (standardPeople && (
                      <AudiencePeoplePanel
                        people={people}
                        onChange={onPeopleChange}
                      />
                    ))}
                </div>
              )}
            </div>
          )}
        </div>
      )}
    </div>
  );
};
