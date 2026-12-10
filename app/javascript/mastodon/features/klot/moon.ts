import type { Phase } from 'mastodon/api/klot';
import { getMoonAge } from 'mastodon/features/events/components/celestial_calendar';

// Your cycle against the real moon (mangobee's Kommons proposal, "Syncing
// inflow & klot together"). The moon is Inflow's own reckoning
// (celestial_calendar.ts), worked out in the browser like the rest of the
// sky; nothing here reaches the server.

export const LUNAR_MONTH = 29.53058867;

// The moon's month in four, each centred on its turning point, so "new"
// is the 3.7 days either side of the new moon.
export type MoonQuarter = 'new' | 'waxing' | 'full' | 'waning';

// The ring draws each quarter with the moon it already uses for the
// matching phase: menstrual is the new moon, ovulatory the full.
export const QUARTER_SHAPE: Record<MoonQuarter, Phase> = {
  new: 'menstrual',
  waxing: 'follicular',
  full: 'ovulatory',
  waning: 'luteal',
};

export const moonQuarter = (age: number): MoonQuarter => {
  const turn = age / LUNAR_MONTH;
  if (turn < 0.125 || turn >= 0.875) return 'new';
  if (turn < 0.375) return 'waxing';
  if (turn < 0.625) return 'full';
  return 'waning';
};

// The moon's age at midday on an ISO day.
export const moonAgeOn = (iso: string): number =>
  getMoonAge(new Date(`${iso}T12:00:00`));

// Your cycle and the moon are in step when you are as far round your ring
// as the moon is round its month, within an eighth of a turn.
export const inStepWithMoon = (
  dayOfCycle: number,
  cycleLength: number,
  age: number,
): boolean => {
  const gap = Math.abs((dayOfCycle - 0.5) / cycleLength - age / LUNAR_MONTH);
  return Math.min(gap, 1 - gap) < 0.125;
};

export interface MoonPattern {
  quarter: MoonQuarter | null; // null: no quarter holds most of them
  count: number;
  total: number;
}

// Which moon your periods start under, from the last six (the ones the
// cycle length is drawn from). Needs three before it says anything.
export const moonPattern = (
  startsNewestFirst: string[],
): MoonPattern | null => {
  const starts = startsNewestFirst.slice(0, 6);
  if (starts.length < 3) return null;

  const counts = new Map<MoonQuarter, number>();
  starts.forEach((iso) => {
    const quarter = moonQuarter(moonAgeOn(iso));
    counts.set(quarter, (counts.get(quarter) ?? 0) + 1);
  });

  let top: MoonQuarter | null = null;
  let count = 0;
  counts.forEach((n, quarter) => {
    if (n > count) {
      top = quarter;
      count = n;
    }
  });

  return count * 2 > starts.length
    ? { quarter: top, count, total: starts.length }
    : { quarter: null, count: 0, total: starts.length };
};
