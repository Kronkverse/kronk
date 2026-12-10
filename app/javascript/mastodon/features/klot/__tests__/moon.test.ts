import { addDays } from '../dates';
import { inStepWithMoon, moonAgeOn, moonPattern, moonQuarter } from '../moon';

describe('moonQuarter', () => {
  it('splits the month into four around its turning points', () => {
    expect(moonQuarter(0)).toBe('new');
    expect(moonQuarter(28)).toBe('new');
    expect(moonQuarter(7)).toBe('waxing');
    expect(moonQuarter(14.8)).toBe('full');
    expect(moonQuarter(22)).toBe('waning');
  });

  it('reads the new moon of 2000-01-06 as new', () => {
    expect(moonQuarter(moonAgeOn('2000-01-06'))).toBe('new');
  });
});

describe('inStepWithMoon', () => {
  it('is in step when bleeding at the new moon', () => {
    expect(inStepWithMoon(1, 28, 0.5)).toBe(true);
    expect(inStepWithMoon(1, 28, 29)).toBe(true);
  });

  it('is out of step half a turn apart', () => {
    expect(inStepWithMoon(1, 28, 14.8)).toBe(false);
  });
});

describe('moonPattern', () => {
  const start = '2026-01-03';

  it('says nothing before three periods', () => {
    expect(moonPattern([start, addDays(start, 59)])).toBeNull();
  });

  it('finds the moon most periods start under', () => {
    // Two lunar months are 59.06 days, so these share a moon.
    const starts = [addDays(start, 118), addDays(start, 59), start];
    expect(moonPattern(starts)).toEqual({
      quarter: moonQuarter(moonAgeOn(start)),
      count: 3,
      total: 3,
    });
  });

  it('names no moon when they are spread round it', () => {
    // A quarter of a lunar month apart, so each in a different quarter.
    const starts = [0, 7, 15, 22].map((d) => addDays(start, d));
    expect(moonPattern(starts)).toEqual({ quarter: null, count: 0, total: 4 });
  });
});
