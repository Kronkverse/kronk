import { eventDays } from '../event_days';

describe('eventDays', () => {
  it('is the start day alone when there is no end', () => {
    expect(eventDays('2026-12-05T19:00:00')).toEqual(['2026-12-05']);
  });

  it('is one day when the event ends the day it starts', () => {
    expect(eventDays('2026-12-05T19:00:00', '2026-12-05T23:00:00')).toEqual([
      '2026-12-05',
    ]);
  });

  it('runs from the start day to the end day', () => {
    expect(eventDays('2026-12-05T16:00:00', '2026-12-07T11:00:00')).toEqual([
      '2026-12-05',
      '2026-12-06',
      '2026-12-07',
    ]);
  });

  it('crosses a month end', () => {
    expect(eventDays('2026-12-31T20:00:00', '2027-01-01T02:00:00')).toEqual([
      '2026-12-31',
      '2027-01-01',
    ]);
  });

  it('ignores an end before the start', () => {
    expect(eventDays('2026-12-05T19:00:00', '2026-12-04T19:00:00')).toEqual([
      '2026-12-05',
    ]);
  });
});
