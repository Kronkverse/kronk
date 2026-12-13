// Date → local-day ISO string (YYYY-MM-DD). Matches what the
// birthdays API returns for its `date` field.
export const isoLocal = (date: Date): string =>
  `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;

// Every local day an event is on, from its start to its end (Kommons
// "Lineup"): a three-day festival marks three tiles, not just the first.
// No end, or an end before the start, means the start day alone.
export const eventDays = (start: string, end?: string | null): string[] => {
  const day = new Date(start);
  const last = new Date(end ?? start);
  day.setHours(0, 0, 0, 0);
  const days = [isoLocal(day)];
  for (;;) {
    day.setDate(day.getDate() + 1);
    if (day > last) return days;
    days.push(isoLocal(day));
  }
};
