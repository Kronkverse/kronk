import { useEffect, useState } from 'react';

import classNames from 'classnames';
import { Link } from 'react-router-dom';

import type { IconProp } from 'mastodon/components/icon';
import { Icon } from 'mastodon/components/icon';

// Kronk's dashboard: one layout for a space's own page, so a dashboard
// reads the same wherever it is (Tal, 2026-12-15: "a standard,
// recognisable layout for dashboards across kronk"). Built from the Me
// dashboard (docs/spaces/profile.md, Me: the dashboard), its first user.
//
//        [top: a row of small squares or icons]
//   ┌────────┐      o  o      ┌────────┐
//   │  left  │    o (centre) o │ right  │
//   └────────┘      o  o      └────────┘
//   ┌────────────────────────────────────┐
//   │               bottom               │
//   └────────────────────────────────────┘
//
// The centre is a `<KronkWheel>` round the space's picture (your avatar,
// a Krew's photo). Each box is a `<DashboardBox>`: a heading, a few
// `<DashboardRow>`s that each open the thing in its own space, and a
// quiet line when there are none. A glance, not a second inbox: nothing
// is answered in a box. What fills each slot is the space's choice.
// Below the width for three columns the wheel takes its own row and the
// two side boxes sit under it; on a phone they show pictures only.

export const Dashboard: React.FC<{
  top?: React.ReactNode;
  left?: React.ReactNode;
  centre: React.ReactNode;
  right?: React.ReactNode;
  bottom?: React.ReactNode;
  className?: string;
}> = ({ top, left, centre, right, bottom, className }) => (
  <div className={classNames('space-dash', className)}>
    {top && <div className='space-dash__top'>{top}</div>}
    <div className='space-dash__middle'>
      {left && <div className='space-dash__left'>{left}</div>}
      <div className='space-dash__centre'>{centre}</div>
      {right && <div className='space-dash__right'>{right}</div>}
    </div>
    {bottom && <div className='space-dash__bottom'>{bottom}</div>}
  </div>
);

export const DashboardRow: React.FC<{
  to: string;
  title: React.ReactNode;
  line?: React.ReactNode;
  image?: string | null;
  icon?: IconProp;
  iconId?: string;
}> = ({ to, title, line, image, icon, iconId }) => (
  <li>
    <Link to={to} className='space-dash__row'>
      {image ? (
        <img className='space-dash__row-pic' src={image} alt='' />
      ) : (
        icon && (
          <span className='space-dash__row-pic space-dash__row-pic--icon'>
            <Icon id={iconId ?? 'space'} icon={icon} />
          </span>
        )
      )}
      <span className='space-dash__row-text'>
        <span className='space-dash__row-title'>{title}</span>
        {line && <span className='space-dash__row-line'>{line}</span>}
      </span>
    </Link>
  </li>
);

export const DashboardBox: React.FC<{
  title: string;
  // Where the heading goes: the space the box glances at.
  to?: string;
  empty: string;
  children: React.ReactNode[];
  className?: string;
}> = ({ title, to, empty, children, className }) => {
  const rows = children.filter(Boolean);
  return (
    <section className={classNames('space-dash__box', className)}>
      <h2 className='korner-section-heading'>
        {to ? <Link to={to}>{title}</Link> : title}
      </h2>
      {rows.length > 0 ? (
        <ul>{rows}</ul>
      ) : (
        <p className='space-dash__empty'>{empty}</p>
      )}
    </section>
  );
};

// A box's data, loaded once per `load` (keep it stable: a module
// function, or one held in state). A failed load leaves the box empty
// rather than breaking the page.
export const useDashboardLoad = <T,>(load: () => Promise<T>): T | null => {
  const [data, setData] = useState<T | null>(null);
  useEffect(() => {
    let cancelled = false;
    setData(null);
    load()
      .then((d) => {
        if (!cancelled) setData(d);
        return undefined;
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [load]);
  return data;
};
