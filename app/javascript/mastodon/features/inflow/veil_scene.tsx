import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { createPortal } from 'react-dom';

import { defineMessages, useIntl } from 'react-intl';

import CloseIcon from '@/material-icons/400-24px/close.svg?react';
import { Icon } from 'mastodon/components/icon';
import {
  getMoonIllumination,
  getMoonPhaseName,
  getMoonRiseSet,
  getMoonSign,
  getNextMoonPhase,
  getDaylightInfo,
} from 'mastodon/features/events/components/celestial_calendar';
import type { ZodiacSign } from 'mastodon/features/events/components/celestial_calendar';
import { PHASES } from 'mastodon/features/klot/phases';
import { setKosmosBrightness } from 'mastodon/features/kosmos/brightness';

import { buildDailyIntegrationText } from './components/daily_integration';
import { useOwnPhase } from './own_phase';
import { skyPlace, useSkyPlace } from './sky_place';

const messages = defineMessages({
  close: {
    id: 'inflow.veil.close',
    defaultMessage: 'Close the InFlow veil',
  },
  reopen: {
    id: 'inflow.veil.reopen',
    defaultMessage: 'Reopen the InFlow veil',
  },
  title: { id: 'inflow.veil.title', defaultMessage: 'Beyond the veil' },
  lit: { id: 'inflow.veil.lit', defaultMessage: '{percent}% lit' },
  tapToReopen: {
    id: 'inflow.veil.tap_to_reopen',
    defaultMessage: 'tap to reopen',
  },
  moonrise: { id: 'inflow.veil.moonrise', defaultMessage: 'Moonrise' },
  moonset: { id: 'inflow.veil.moonset', defaultMessage: 'Moonset' },
  sunrise: { id: 'inflow.veil.sunrise', defaultMessage: 'Sunrise' },
  sunset: { id: 'inflow.veil.sunset', defaultMessage: 'Sunset' },
  inSign: { id: 'inflow.veil.in_sign', defaultMessage: 'in {sign}' },
  nextFull: { id: 'inflow.veil.next_full', defaultMessage: 'Full moon' },
  nextNew: { id: 'inflow.veil.next_new', defaultMessage: 'New moon' },
  ownPhase: {
    id: 'inflow.veil.own_phase',
    defaultMessage: 'Your sacred moon: {phase}, day {day}',
  },
});

// The moon's zodiac sign, by name.
const signs = defineMessages<ZodiacSign>({
  aries: { id: 'inflow.veil.sign.aries', defaultMessage: 'Aries' },
  taurus: { id: 'inflow.veil.sign.taurus', defaultMessage: 'Taurus' },
  gemini: { id: 'inflow.veil.sign.gemini', defaultMessage: 'Gemini' },
  cancer: { id: 'inflow.veil.sign.cancer', defaultMessage: 'Cancer' },
  leo: { id: 'inflow.veil.sign.leo', defaultMessage: 'Leo' },
  virgo: { id: 'inflow.veil.sign.virgo', defaultMessage: 'Virgo' },
  libra: { id: 'inflow.veil.sign.libra', defaultMessage: 'Libra' },
  scorpio: { id: 'inflow.veil.sign.scorpio', defaultMessage: 'Scorpio' },
  sagittarius: {
    id: 'inflow.veil.sign.sagittarius',
    defaultMessage: 'Sagittarius',
  },
  capricorn: { id: 'inflow.veil.sign.capricorn', defaultMessage: 'Capricorn' },
  aquarius: { id: 'inflow.veil.sign.aquarius', defaultMessage: 'Aquarius' },
  pisces: { id: 'inflow.veil.sign.pisces', defaultMessage: 'Pisces' },
});

// The InFlow veil — the feed parts to reveal a night sky that was always there.
//
// The night sky (moon + stars + reading) is a *fixed* backdrop: it does not
// scroll. There is an opening (aperture) in the feed, and the fixed sky is
// clipped to whatever slice of that opening is on screen — so as the post above
// scrolls up its lower edge uncovers the stationary moon (it emerges from
// underneath), you gaze at it while you read, and the post below then slides up
// and covers it over again. The sky is rendered through a portal to <body> so
// it escapes the feed's `contain`/overflow and can truly pin to the viewport.
// All data is live for tonight's sky.

function placeDateParts(now: Date): {
  year: number;
  month: number;
  day: number;
} {
  const fmt = new Intl.DateTimeFormat('en-AU', {
    timeZone: skyPlace().tz,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  });
  const parts = fmt.formatToParts(now);
  const read = (type: string): number =>
    parseInt(parts.find((p) => p.type === type)?.value ?? '0', 10);
  return { year: read('year'), month: read('month'), day: read('day') };
}

// YYYY-MM-DD where the sky is read (see sky_place.ts) — the "day" key the
// veil collapses against. Anchoring to that place keeps the veil's daily reopen tied
// to the same day-boundary as the sky data (moonrise/set, daylight),
// rather than the user's local midnight which would drift.
function placeDayKey(now: Date = new Date()): string {
  const { year, month, day } = placeDateParts(now);
  return `${year}-${String(month).padStart(2, '0')}-${String(day).padStart(2, '0')}`;
}

// Persistence key for "veil was collapsed by the user on this day". If
// the stored value matches today's day key, the veil starts
// collapsed; otherwise it starts expanded — so a new day intentionally
// reopens the veil for everyone.
const COLLAPSE_STORAGE_KEY = 'kronk.inflow_veil.collapsed_on';

function readCollapsedOn(): string | null {
  if (typeof window === 'undefined') return null;
  try {
    return window.localStorage.getItem(COLLAPSE_STORAGE_KEY);
  } catch {
    return null;
  }
}

function writeCollapsedOn(dayKey: string): void {
  if (typeof window === 'undefined') return;
  try {
    window.localStorage.setItem(COLLAPSE_STORAGE_KEY, dayKey);
  } catch {
    // Silent — persistence is best-effort. If storage is unavailable
    // (private mode, quota, etc.), the veil just re-expands next mount.
  }
}

// The sky's day, kept current while the app stays open: a phone can
// leave the home feed mounted for days, and the sky is read for a day.
// Checked each minute and whenever the app comes back into view.
export function useSkyDay(): string {
  const [dayKey, setDayKey] = useState(() => placeDayKey());

  useEffect(() => {
    const check = () => {
      setDayKey(placeDayKey());
    };
    const onVisible = () => {
      if (document.visibilityState === 'visible') check();
    };
    const timer = window.setInterval(check, 60 * 1000);
    document.addEventListener('visibilitychange', onVisible);
    window.addEventListener('focus', check);
    return () => {
      window.clearInterval(timer);
      document.removeEventListener('visibilitychange', onVisible);
      window.removeEventListener('focus', check);
    };
  }, []);

  return dayKey;
}

// getMoonPhaseName returns a snake_case key (e.g. "full_moon").
function fmtPhase(name: string): string {
  return name
    .split('_')
    .map((w) => w.charAt(0).toUpperCase() + w.slice(1))
    .join(' ');
}

// "Mon 24 Nov, 14:53" where the sky is read.
function fmtWhen(d: Date): string {
  return d.toLocaleString('en-AU', {
    timeZone: skyPlace().tz,
    weekday: 'short',
    day: 'numeric',
    month: 'short',
    hour: 'numeric',
    minute: '2-digit',
    hour12: false,
  });
}

function fmtTime(d: Date | null): string {
  if (!d) return '—';
  return d.toLocaleTimeString('en-AU', {
    timeZone: skyPlace().tz,
    hour: 'numeric',
    minute: '2-digit',
    hour12: false,
  });
}

// A phase-accurate moon: the terminator shadow slides across the disc by the
// live illumination (waning → shadow on the right). Silver face is physical,
// the shadow is the Kosmos void. The shadow disc is clipped to the moon disc
// via <clipPath>, so the terminator only exists inside the moon — never
// as a half-disc leaking past the moon's edge (the filter blur was extending
// the shadow's visible footprint outside the disc; see 2026-07-31 screenshot).
const VeilMoon: React.FC<{ illumination: number; waning: boolean }> = ({
  illumination,
  waning,
}) => {
  const R = 70;
  const cx = 100;
  const cy = 100;
  const offset = 2 * R * illumination;
  const shadowCx = waning ? cx + offset : cx - offset;

  return (
    <svg className='inflow-veil__moon' viewBox='0 0 200 200' aria-hidden='true'>
      <defs>
        <radialGradient id='veil-moon-face' cx='40%' cy='34%' r='78%'>
          <stop offset='0%' stopColor='#f6f4fc' />
          <stop offset='55%' stopColor='#dad7ec' />
          <stop offset='100%' stopColor='#b3afce' />
        </radialGradient>
        <filter
          id='veil-moon-soft'
          x='-30%'
          y='-30%'
          width='160%'
          height='160%'
        >
          <feGaussianBlur stdDeviation='6' />
        </filter>
        <clipPath id='veil-moon-disc'>
          <circle cx={cx} cy={cy} r={R} />
        </clipPath>
      </defs>
      <circle cx={cx} cy={cy} r={R} fill='url(#veil-moon-face)' />
      <circle cx='78' cy='76' r='9' fill='#c4c1da' opacity='0.5' />
      <circle cx='118' cy='124' r='7' fill='#c4c1da' opacity='0.45' />
      <circle cx='92' cy='120' r='5' fill='#c4c1da' opacity='0.4' />
      <circle cx='66' cy='108' r='4' fill='#c4c1da' opacity='0.35' />
      {illumination < 0.985 && (
        <g clipPath='url(#veil-moon-disc)'>
          <circle
            cx={shadowCx}
            cy={cy}
            r={R}
            fill='var(--kosmos-void, #040309)'
            filter='url(#veil-moon-soft)'
          />
        </g>
      )}
    </svg>
  );
};

export const VeilScene: React.FC = () => {
  const intl = useIntl();
  const apertureRef = useRef<HTMLDivElement>(null);
  const nightskyRef = useRef<HTMLDivElement>(null);

  // Start collapsed if the user collapsed the veil earlier today
  // (the sky's day). A fresh day always starts expanded — that's the
  // "daily reopen" behaviour.
  const dayKey = useSkyDay();
  const [expanded, setExpanded] = useState<boolean>(() => {
    return readCollapsedOn() !== dayKey;
  });

  // Tracks whether the current expanded view is the result of a
  // deliberate reopen (user tapped the pill) as opposed to the
  // initial expanded-because-fresh-day state. A close (×) button
  // only surfaces after a manual reopen — the first-of-the-day view
  // still relies on scroll-past + dwell to fold itself away.
  const [openedManually, setOpenedManually] = useState(false);

  // A new day while the app is open reopens the veil, as a fresh load would.
  const [shownDay, setShownDay] = useState(dayKey);
  if (shownDay !== dayKey) {
    setShownDay(dayKey);
    setExpanded(readCollapsedOn() !== dayKey);
    setOpenedManually(false);
  }

  // Reopen is session-only: it flips the local state back to expanded
  // but does NOT clear the stored day key. If the user drops out of
  // view again, dwell tracking below could re-persist the day key —
  // fine; the day key is idempotent.
  const handleExpand = useCallback(() => {
    setOpenedManually(true);
    setExpanded(true);
  }, []);

  // Explicit close — only wired to the × button that appears after
  // a manual reopen. Writes today's day key (in case the user
  // reopened before dwell had fired) and collapses.
  const handleClose = useCallback(() => {
    writeCollapsedOn(placeDayKey());
    setExpanded(false);
  }, []);

  // A body-level host for the fixed night sky, so it escapes the feed's
  // overflow/contain and pins to the viewport.
  const [host] = useState<HTMLElement | null>(() =>
    typeof document === 'undefined' ? null : document.createElement('div'),
  );

  const place = useSkyPlace();
  const own = useOwnPhase();
  const sky = useMemo(() => {
    const now = new Date();
    const { year, month, day } = placeDateParts(now);
    const illum = getMoonIllumination(now);
    const tomorrow = new Date(now.getTime() + 24 * 60 * 60 * 1000);
    const waning = getMoonIllumination(tomorrow) < illum;
    return {
      illum,
      waning,
      phase: getMoonPhaseName(now),
      moon: getMoonRiseSet(year, month, day, place.lat, place.lon),
      daylight: getDaylightInfo(year, month, day, place.lat, place.lon),
      reflection: buildDailyIntegrationText(),
      sign: getMoonSign(now),
      nextFull: getNextMoonPhase(now, 'full'),
      nextNew: getNextMoonPhase(now, 'new'),
    };
    // dayKey: read the sky again when the day turns.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [place, dayKey]);

  useEffect(() => {
    if (!host) return;
    host.className = 'inflow-veil__host';
    document.body.appendChild(host);
    return () => {
      host.remove();
    };
  }, [host]);

  useEffect(() => {
    if (!expanded) return;
    const aperture = apertureRef.current;
    const nightsky = nightskyRef.current;
    if (!aperture || !nightsky) return;

    const setUnit = () => {
      aperture.style.setProperty('--veil-vh', `${window.innerHeight}px`);
    };
    setUnit();

    // Clip the fixed night sky to the on-screen slice of the aperture. The sky
    // itself never moves; the clip edges are the edges of the posts above and
    // below, so scrolling uncovers and re-covers the stationary moon.
    const frame = () => {
      const r = aperture.getBoundingClientRect();
      const v = window.innerHeight;
      const top = Math.min(v, Math.max(0, r.top));
      const bot = Math.min(v, Math.max(0, r.bottom));
      nightsky.style.clipPath = `inset(${top.toFixed(1)}px 0 ${(v - bot).toFixed(1)}px 0)`;
      // Reveal the *shared* KronkKosmos rather than a bespoke starfield: drive
      // its global brightness scalar from how much of the opening is on screen.
      // The ambient sky (0) swells toward its full reveal ceiling (1) as the
      // aperture fills the viewport, then falls back as it scrolls away — so the
      // moon and reading (this scene) sit over the same stars seen everywhere.
      const reveal = v > 0 ? Math.min(1, Math.max(0, bot - top) / v) : 0;
      setKosmosBrightness(reveal);
    };

    let rafId = 0;
    let running = false;
    const loop = () => {
      frame();
      if (running) rafId = requestAnimationFrame(loop);
    };
    const start = () => {
      if (!running) {
        running = true;
        nightsky.classList.add('is-open');
        // The home feed paints an opaque var(--kosmos-void) over the shared
        // KronkKosmos canvas (see _kronk_feed_float.scss); dropping it to
        // transparent while the veil is open lets that real canvas show
        // through the aperture — the same reveal the Stage routes already get.
        document.body.classList.add('inflow-veil-revealing');
        rafId = requestAnimationFrame(loop);
      }
    };
    const stop = () => {
      running = false;
      if (rafId) cancelAnimationFrame(rafId);
      rafId = 0;
      nightsky.classList.remove('is-open');
      document.body.classList.remove('inflow-veil-revealing');
      // Return the shared sky to its ambient (threshold-of-perception) level
      // once the opening is off screen.
      setKosmosBrightness(0);
    };

    // Reveal the sky only while the opening is on (or near) screen.
    const io = new IntersectionObserver(
      (entries) => {
        if (entries.some((e) => e.isIntersecting)) start();
        else stop();
      },
      { rootMargin: '200px 0px' },
    );
    io.observe(aperture);

    const onResize = () => {
      setUnit();
      frame();
    };
    window.addEventListener('resize', onResize);
    frame();

    return () => {
      io.disconnect();
      if (rafId) cancelAnimationFrame(rafId);
      window.removeEventListener('resize', onResize);
      // Never leave the shared sky stuck bright, or the feed stuck transparent,
      // if we unmount mid-reveal.
      document.body.classList.remove('inflow-veil-revealing');
      setKosmosBrightness(0);
    };
  }, [host, expanded]);

  // Dwell tracker — mark the veil as seen once the user has spent
  // enough time on it, but defer the actual collapse until they've
  // scrolled away. Two separate signals:
  //
  // (1) dwellReached — the user has been on the veil ≥ threshold.
  //     Persist today's day key at this moment (idempotent).
  //     Does NOT flip local state — user is still looking at the veil,
  //     collapsing under them would be jarring.
  //
  // (2) aperture leaves the viewport AFTER dwellReached — safe to
  //     collapse now. The user sees nothing (they're already past it);
  //     if they scroll back up, they get the pill instead of the veil.
  //
  // Threshold ~7s: long enough to comfortably read the reflection +
  // glance at the almanac (~40 words + 4 short lines).
  useEffect(() => {
    if (!expanded) return;
    const aperture = apertureRef.current;
    if (!aperture) return;

    const DWELL_THRESHOLD_MS = 7000;
    let dwellStart: number | null = null;
    let dwellTotal = 0;
    let dwellReached = false;

    const persistIfReady = () => {
      if (!dwellReached && dwellTotal >= DWELL_THRESHOLD_MS) {
        dwellReached = true;
        writeCollapsedOn(placeDayKey());
      }
    };

    const io = new IntersectionObserver(
      (entries) => {
        const entry = entries[0];
        if (!entry) return;

        if (entry.isIntersecting) {
          // Coming into view (or first paint) — start/resume the timer.
          dwellStart = performance.now();
        } else {
          // Leaving the viewport. Accumulate elapsed and, if the user
          // dwelled enough at some point, collapse now that they're
          // looking elsewhere. If they scroll back, the pill shows in
          // place of the veil — they never see the transition itself.
          if (dwellStart !== null) {
            dwellTotal += performance.now() - dwellStart;
            dwellStart = null;
          }
          persistIfReady();
          if (dwellReached) {
            setExpanded(false);
          }
        }
      },
      { threshold: 0.6 },
    );
    io.observe(aperture);

    // Poll while in view so persistIfReady() fires as soon as the
    // threshold is crossed (rather than waiting for the scroll-away).
    // Silent — no visual change while the veil is on screen. The
    // scroll-away branch above is what does the actual collapse.
    const poll = window.setInterval(() => {
      if (dwellReached || dwellStart === null) return;
      const elapsed = performance.now() - dwellStart;
      if (dwellTotal + elapsed >= DWELL_THRESHOLD_MS) {
        dwellReached = true;
        writeCollapsedOn(placeDayKey());
      }
    }, 1000);

    return () => {
      io.disconnect();
      window.clearInterval(poll);
    };
  }, [expanded]);

  const lit = Math.round(sky.illum * 100);

  const nightsky = (
    <div className='inflow-veil__nightsky' ref={nightskyRef}>
      <div className='inflow-veil__scene'>
        {openedManually && (
          <button
            type='button'
            className='inflow-veil__close'
            onClick={handleClose}
            aria-label={intl.formatMessage(messages.close)}
            title={intl.formatMessage(messages.close)}
          >
            <Icon id='times' icon={CloseIcon} />
          </button>
        )}
        <div className='inflow-veil__moonwrap' aria-hidden='true'>
          <div className='inflow-veil__halo' />
          <VeilMoon illumination={sky.illum} waning={sky.waning} />
        </div>
        <div className='inflow-veil__read'>
          <h2 className='inflow-veil__read-title'>
            {intl.formatMessage(messages.title)}
          </h2>
          <div className='inflow-veil__phase'>
            {fmtPhase(sky.phase)} ·{' '}
            {intl.formatMessage(messages.lit, { percent: lit })} ·{' '}
            {intl.formatMessage(messages.inSign, {
              sign: intl.formatMessage(signs[sky.sign]),
            })}
          </div>
          {own?.phase && (
            <div className='inflow-veil__own'>
              {intl.formatMessage(messages.ownPhase, {
                phase: PHASES[own.phase].name,
                day: own.day_of_cycle,
              })}
            </div>
          )}
          <p className='inflow-veil__reflection'>{sky.reflection}</p>
          <div className='inflow-veil__almanac'>
            <span>
              {intl.formatMessage(messages.moonrise)}{' '}
              <b>{fmtTime(sky.moon.rise)}</b>
            </span>
            <span>
              {intl.formatMessage(messages.moonset)}{' '}
              <b>{fmtTime(sky.moon.set)}</b>
            </span>
            <span>
              {intl.formatMessage(messages.sunrise)}{' '}
              <b>{fmtTime(sky.daylight.rise)}</b>
            </span>
            <span>
              {intl.formatMessage(messages.sunset)}{' '}
              <b>{fmtTime(sky.daylight.set)}</b>
            </span>
          </div>
          {/* The next full and new moon, soonest first. */}
          <div className='inflow-veil__almanac inflow-veil__almanac--moons'>
            {(sky.nextFull < sky.nextNew
              ? [
                  [messages.nextFull, sky.nextFull] as const,
                  [messages.nextNew, sky.nextNew] as const,
                ]
              : [
                  [messages.nextNew, sky.nextNew] as const,
                  [messages.nextFull, sky.nextFull] as const,
                ]
            ).map(([label, when]) => (
              <span key={label.id}>
                {intl.formatMessage(label)} <b>{fmtWhen(when)}</b>
              </span>
            ))}
          </div>
        </div>
      </div>
    </div>
  );

  if (!expanded) {
    // Sits in the same feed slot as the expanded veil, just a compact
    // pill instead of a viewport-wide aperture. Clicking reopens the
    // veil for the rest of the session (does not clear the day key —
    // if the user closes again, it stays collapsed).
    return (
      <button
        type='button'
        className='inflow-veil-collapsed'
        onClick={handleExpand}
        aria-label={intl.formatMessage(messages.reopen)}
      >
        <span className='inflow-veil-collapsed__moon' aria-hidden='true'>
          <VeilMoon illumination={sky.illum} waning={sky.waning} />
        </span>
        <span className='inflow-veil-collapsed__body'>
          <span className='inflow-veil-collapsed__title'>
            {intl.formatMessage(messages.title)}
          </span>
          <span className='inflow-veil-collapsed__meta'>
            {fmtPhase(sky.phase)} ·{' '}
            {intl.formatMessage(messages.lit, { percent: lit })} ·{' '}
            {intl.formatMessage(messages.tapToReopen)}
          </span>
        </span>
      </button>
    );
  }

  return (
    <div className='inflow-veil'>
      <div className='inflow-veil__aperture' ref={apertureRef} />
      {host ? createPortal(nightsky, host) : null}
    </div>
  );
};
