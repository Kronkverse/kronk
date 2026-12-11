import { useCallback, useEffect, useMemo, useRef, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import classNames from 'classnames';
import { Link } from 'react-router-dom';

import { apiRequestDelete, apiRequestGet, apiRequestPut } from 'mastodon/api';
import type { ApiKornerJSON } from 'mastodon/api_types/korners';
import { Icon } from 'mastodon/components/icon';
import { useKorners } from 'mastodon/hooks/useKorner';
import { kornerIcon } from 'mastodon/hooks/useKornerIcon';

// The Me dashboard's top: two rows of small korner icons, your pinned
// korners first, then the ones you opened most recently (docs/spaces/
// profile.md, Me: the dashboard). Hold an icon (or right-click it) to pin
// or unpin it. Pins are kept in the per-person Hub order
// (`/api/v1/hub/order`), which nothing else reads; recency is the one the
// sidebar keeps in this browser. Each icon carries its unread count.

const MAX = 12;
const HOLD_MS = 500;
const RECENCY_KEY = 'kronk:korner-recency';

const messages = defineMessages({
  label: { id: 'me_hub.korners.label', defaultMessage: 'Your korners' },
  hint: {
    id: 'me_hub.korners.hint',
    defaultMessage: 'Hold a korner to pin it here',
  },
  pinned: { id: 'me_hub.korners.pinned', defaultMessage: '{name}, pinned' },
  unread: { id: 'me_hub.korners.unread', defaultMessage: '{count} new' },
});

const readRecency = (): Record<string, number> => {
  try {
    return JSON.parse(localStorage.getItem(RECENCY_KEY) ?? '{}') as Record<
      string,
      number
    >;
  } catch {
    return {};
  }
};

const KornerIcon: React.FC<{
  korner: ApiKornerJSON;
  pinned: boolean;
  onTogglePin: (slug: string) => void;
}> = ({ korner, pinned, onTogglePin }) => {
  const intl = useIntl();
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const held = useRef(false);
  const unread = korner.unread_count ?? 0;

  const clear = useCallback(() => {
    if (timer.current) clearTimeout(timer.current);
    timer.current = null;
  }, []);
  const handleDown = useCallback(() => {
    held.current = false;
    clear();
    timer.current = setTimeout(() => {
      held.current = true;
      onTogglePin(korner.slug);
    }, HOLD_MS);
  }, [clear, korner.slug, onTogglePin]);
  // A hold pins; the click that ends it must not also open the korner.
  const handleClick = useCallback((e: React.MouseEvent) => {
    if (held.current) {
      e.preventDefault();
      held.current = false;
    }
  }, []);
  const handleContextMenu = useCallback(
    (e: React.MouseEvent) => {
      e.preventDefault();
      clear();
      onTogglePin(korner.slug);
    },
    [clear, korner.slug, onTogglePin],
  );
  useEffect(() => clear, [clear]);

  const label = pinned
    ? intl.formatMessage(messages.pinned, { name: korner.name })
    : korner.name;

  return (
    <li>
      <Link
        to={`/hub/${korner.slug}`}
        className={classNames('me-dash__korner', {
          'me-dash__korner--pinned': pinned,
        })}
        title={label}
        aria-label={
          unread > 0
            ? `${label}, ${intl.formatMessage(messages.unread, { count: unread })}`
            : label
        }
        onPointerDown={handleDown}
        onPointerUp={clear}
        onPointerLeave={clear}
        onClick={handleClick}
        onContextMenu={handleContextMenu}
      >
        <Icon
          id={korner.icon?.material ?? korner.slug}
          icon={kornerIcon(korner.slug, korner)}
        />
        {unread > 0 && (
          <span className='me-dash__korner-badge' aria-hidden>
            {unread > 99 ? '99+' : unread}
          </span>
        )}
      </Link>
    </li>
  );
};

export const KornerRows: React.FC = () => {
  const intl = useIntl();
  const korners = useKorners();
  const [pins, setPins] = useState<string[]>([]);

  useEffect(() => {
    apiRequestGet<{ order: string[] }>('v1/hub/order')
      .then((r) => {
        setPins(r.order);
        return undefined;
      })
      .catch(() => undefined);
  }, []);

  const handleTogglePin = useCallback(
    (slug: string) => {
      const next = pins.includes(slug)
        ? pins.filter((s) => s !== slug)
        : [...pins, slug];
      setPins(next);
      // The order API takes no empty list: the last unpin clears it.
      const save =
        next.length > 0
          ? apiRequestPut('v1/hub/order', { order: next })
          : apiRequestDelete('v1/hub/order');
      void save.catch(() => undefined);
    },
    [pins],
  );

  const shown = useMemo(() => {
    const live = korners.filter(
      (k) => k.tuned_in !== false && (k.enforced !== false || k.portal?.url),
    );
    const bySlug = new Map(live.map((k) => [k.slug, k]));
    const pinned = pins.flatMap((slug) => bySlug.get(slug) ?? []);
    const recency = readRecency();
    const rest = live
      .filter((k) => !pins.includes(k.slug))
      .sort(
        (a, b) =>
          (recency[b.slug] ?? 0) - (recency[a.slug] ?? 0) ||
          a.name.localeCompare(b.name),
      );
    return [...pinned, ...rest].slice(0, MAX);
  }, [korners, pins]);

  return (
    <nav
      className='me-dash__korners'
      aria-label={intl.formatMessage(messages.label)}
      title={intl.formatMessage(messages.hint)}
    >
      <ul>
        {shown.map((k) => (
          <KornerIcon
            key={k.slug}
            korner={k}
            pinned={pins.includes(k.slug)}
            onTogglePin={handleTogglePin}
          />
        ))}
      </ul>
    </nav>
  );
};
