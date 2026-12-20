import { useCallback, useEffect, useMemo, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';
import type { IntlShape } from 'react-intl';

import { Link } from 'react-router-dom';

import axios from 'axios';

import AddIcon from '@/material-icons/400-24px/add.svg?react';
import FlagIcon from '@/material-icons/400-24px/flag.svg?react';
import HourglassIcon from '@/material-icons/400-24px/hourglass.svg?react';
import api from 'mastodon/api';
import {
  ComposeField,
  ComposeHint,
  ComposeInput,
  ComposeRow,
  ComposeTitle,
} from 'mastodon/components/compose_fields';
import { ComposeShell } from 'mastodon/components/compose_shell';
import { Icon } from 'mastodon/components/icon';
import { KornerPill } from 'mastodon/components/korner_pill';
import { projectPath } from 'mastodon/features/freethedream/components/shared';
import type { KindChoice } from 'mastodon/features/wachuneed/offering_chooser';
import { KindChooser } from 'mastodon/features/wachuneed/offering_chooser';
import { useConfirmDialog } from 'mastodon/hooks/useConfirmDialog';

// An event's schedule (docs/spaces/kalendar.md, Schedule; Tal, 2026-11-18):
// what happens when, as a grid with a column for each day and the times
// running down, so a weekend reads side by side and a single day is a
// list. One schedule per event: on its own its host keeps it; Konnected to
// a projekt, anyone in the projekt does, from the projekt's page or the
// event's, and both show the same lines. On a phone the page stays
// vertical and the days scroll sideways, the next one peeking in. A
// projekt can keep a schedule of its own with no event (Tal, 2026-12-13):
// the same grid with no event to frame it, so every column has its date.
//
// A line is an Activity, which runs a while and so has an end (a workshop,
// a ceremony), or a Checkpoint, a single moment (an arrival). Add asks which
// first, as Wachuneed's + does; on the grid an Activity spans its time and
// a Checkpoint is a purple line (Kommons "Schedule", Tal, 2026-12-20). A
// line is a Checkpoint exactly when it has no end.

const messages = defineMessages({
  title: { id: 'kalendar.schedule.title', defaultMessage: 'Schedule' },
  eventStarts: {
    id: 'kalendar.schedule.event_starts',
    defaultMessage: 'Starts',
  },
  eventEnds: { id: 'kalendar.schedule.event_ends', defaultMessage: 'Ends' },
  add: { id: 'kalendar.schedule.add', defaultMessage: 'Add' },
  activity: { id: 'kalendar.schedule.activity', defaultMessage: 'Activity' },
  checkpoint: {
    id: 'kalendar.schedule.checkpoint',
    defaultMessage: 'Checkpoint',
  },
  at: { id: 'kalendar.schedule.at', defaultMessage: 'At' },
  keptBy: {
    id: 'kalendar.schedule.kept_by',
    defaultMessage: 'Kept by the people in {projekt}.',
  },
  until: { id: 'kalendar.schedule.until', defaultMessage: 'until {time}' },
  newLine: {
    id: 'kalendar.schedule.new_line',
    defaultMessage: 'Add to the schedule',
  },
  editLine: {
    id: 'kalendar.schedule.edit_line',
    defaultMessage: 'Change this line',
  },
  save: { id: 'kalendar.schedule.save', defaultMessage: 'Save' },
  saving: { id: 'kalendar.schedule.saving', defaultMessage: 'Saving…' },
  what: { id: 'kalendar.schedule.what', defaultMessage: 'What happens' },
  day: { id: 'kalendar.schedule.day', defaultMessage: 'Day' },
  starts: { id: 'kalendar.schedule.starts', defaultMessage: 'Starts' },
  ends: { id: 'kalendar.schedule.ends', defaultMessage: 'Ends' },
  note: { id: 'kalendar.schedule.note', defaultMessage: 'Note (optional)' },
  notePlaceholder: {
    id: 'kalendar.schedule.note_placeholder',
    defaultMessage: 'Where, who, what to bring',
  },
  hint: {
    id: 'kalendar.schedule.hint',
    defaultMessage: 'Times are the event’s own, the same for everyone.',
  },
  hintOwn: {
    id: 'kalendar.schedule.hint_own',
    defaultMessage: 'Times are the projekt’s own, the same for everyone.',
  },
  remove: {
    id: 'kalendar.schedule.remove',
    defaultMessage: 'Take off the schedule',
  },
  removeTitle: {
    id: 'kalendar.schedule.remove_title',
    defaultMessage: 'Take “{title}” off the schedule?',
  },
  removeConfirm: {
    id: 'kalendar.schedule.remove_confirm',
    defaultMessage: 'Take it off',
  },
});

export interface ScheduleLine {
  id: string;
  day: string;
  start: string;
  end: string | null;
  title: string;
  note: string;
}

export interface Schedule {
  lines: ScheduleLine[];
  can_edit: boolean;
  projekt: {
    id: string;
    slug: string;
    krew_slug: string | null;
    title: string;
  } | null;
}

type LineKind = 'activity' | 'checkpoint';
const kindOf = (line: ScheduleLine): LineKind =>
  line.end ? 'activity' : 'checkpoint';

export const fetchSchedule = async (eventId: string) =>
  (await api().get<Schedule>(`/api/v1/events/${eventId}/schedule`)).data;

// The longest an event's own dates make columns for; a line on a day
// outside them still gets its column.
const MAX_EVENT_DAYS = 14;

const pad = (n: number) => String(n).padStart(2, '0');
const dayKey = (d: Date) =>
  `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
const fromDayKey = (key: string) => {
  const [y, m, d] = key.split('-').map(Number);
  return new Date(y ?? 1970, (m ?? 1) - 1, d ?? 1);
};

// The days the event runs over, as seen here, then any other day a line
// is on: the schedule's columns, in order. With no event, just the lines'.
export const scheduleDays = (
  startTime: string | null,
  endTime: string | null,
  lines: ScheduleLine[],
): string[] => {
  const days = new Set<string>();
  lines.forEach((line) => days.add(line.day));
  if (!startTime) return Array.from(days).sort();
  const start = new Date(startTime);
  const end = endTime ? new Date(endTime) : start;
  const cursor = new Date(
    start.getFullYear(),
    start.getMonth(),
    start.getDate(),
  );
  for (let i = 0; i < MAX_EVENT_DAYS && cursor <= end; i++) {
    days.add(dayKey(cursor));
    cursor.setDate(cursor.getDate() + 1);
  }
  if (days.size === 0) days.add(dayKey(start));
  return Array.from(days).sort();
};

const formatClock = (intl: IntlShape, clock: string) => {
  const [h, m] = clock.split(':').map(Number);
  return intl.formatTime(new Date(2000, 0, 1, h ?? 0, m ?? 0), {
    hour: 'numeric',
    minute: '2-digit',
  });
};

const formatDay = (intl: IntlShape, key: string) =>
  intl.formatDate(fromDayKey(key), {
    weekday: 'short',
    day: 'numeric',
    month: 'short',
  });

const failure = (e: unknown): string => {
  if (axios.isAxiosError(e)) {
    const data = e.response?.data as { error?: unknown } | undefined;
    if (typeof data?.error === 'string') return data.error;
    return e.message;
  }
  return e instanceof Error ? e.message : String(e);
};

// Where the event itself starts and ends on the grid: a day and a clock.
const clockKey = (d: Date) => `${pad(d.getHours())}:${pad(d.getMinutes())}`;
const eventBounds = (startTime: string | null, endTime: string | null) => {
  if (!startTime) return { start: null, end: null };
  const start = new Date(startTime);
  const end = endTime ? new Date(endTime) : null;
  return {
    start: `${dayKey(start)} ${clockKey(start)}`,
    end: end ? `${dayKey(end)} ${clockKey(end)}` : null,
  };
};

// The grid: a time down the side, a column for each day (a heading over
// each only when there is more than one). Each time has two rows: first a
// thin one for what happens at that moment (Checkpoints, and the event's own
// start and end, so an empty schedule is already the frame of the event,
// Kommons "Schedule", 2026-12-11), then one where Activities start. An
// Activity runs down to its end time's row; Activities that overlap sit side
// by side, each day as wide as it needs. With no event there is nothing to
// mark, and each day has its heading.
const ScheduleGrid: React.FC<{
  days: string[];
  lines: ScheduleLine[];
  startTime: string | null;
  endTime: string | null;
  onPick?: (line: ScheduleLine) => void;
}> = ({ days, lines, startTime, endTime, onPick }) => {
  const intl = useIntl();
  const bounds = useMemo(
    () => eventBounds(startTime, endTime),
    [startTime, endTime],
  );
  const boundLabel = (cell: string) =>
    cell === bounds.start
      ? intl.formatMessage(messages.eventStarts)
      : cell === bounds.end
        ? intl.formatMessage(messages.eventEnds)
        : null;
  const times = useMemo(
    () =>
      Array.from(
        new Set([
          ...lines.map((line) => line.start),
          ...lines.flatMap((line) => (line.end ? [line.end] : [])),
          ...[bounds.start, bounds.end]
            .filter((cell): cell is string => cell !== null)
            .filter((cell) => days.includes(cell.slice(0, 10)))
            .map((cell) => cell.slice(11)),
        ]),
      ).sort(),
    [lines, bounds, days],
  );
  const multi = days.length > 1 || !startTime;
  const headRows = multi ? 1 : 0;
  // A time's moment row; the row after it is where Activities start.
  const rowOf = (time: string) => times.indexOf(time) * 2 + 1 + headRows;

  const { checkpoints, lanes, laneOf } = useMemo(() => {
    const byCell = new Map<string, ScheduleLine[]>();
    const lanesByDay = new Map<string, number>();
    const lane = new Map<string, number>();
    lines
      .filter((line) => !line.end)
      .forEach((line) => {
        const key = `${line.day} ${line.start}`;
        byCell.set(key, [...(byCell.get(key) ?? []), line]);
      });
    days.forEach((day) => {
      // Each Activity takes the first lane free by its start.
      const laneEnds: string[] = [];
      lines
        .filter((line) => line.day === day && line.end)
        .sort(
          (a, b) =>
            a.start.localeCompare(b.start) ||
            (a.end ?? '').localeCompare(b.end ?? ''),
        )
        .forEach((line) => {
          const end = line.end ?? line.start;
          let free = laneEnds.findIndex((until) => until <= line.start);
          if (free === -1) {
            free = laneEnds.length;
            laneEnds.push(end);
          } else {
            laneEnds[free] = end;
          }
          lane.set(line.id, free);
        });
      lanesByDay.set(day, Math.max(1, laneEnds.length));
    });
    return { checkpoints: byCell, lanes: lanesByDay, laneOf: lane };
  }, [lines, days]);

  const dayColumn = new Map<string, number>();
  let column = 2;
  days.forEach((day) => {
    dayColumn.set(day, column);
    column += lanes.get(day) ?? 1;
  });
  const columns = days
    .map((day) => {
      const n = lanes.get(day) ?? 1;
      // With days side by side each is wide enough to read
      // (--schedule-day-min), and a day with Activities side by side widens
      // so each lane still holds a word; one day just shares the width out.
      const min = multi
        ? `max(calc(var(--schedule-day-min) / ${n}), 5.5rem)`
        : '0';
      return `repeat(${n}, minmax(${min}, 1fr))`;
    })
    .join(' ');
  // Each time's moment row fits its content; the row after it, where
  // Activities start, has some height of its own, so an Activity's block
  // grows with the times it runs past. The last time only ends things.
  const rows = [
    ...(multi ? ['auto'] : []),
    ...times.map((_, i) =>
      i < times.length - 1 ? 'auto minmax(2rem, auto)' : 'auto auto',
    ),
  ].join(' ');
  const spanDay = (day: string) =>
    `${dayColumn.get(day) ?? 2} / span ${lanes.get(day) ?? 1}`;

  return (
    <div
      className={`event-schedule__scroll${multi ? ' event-schedule__scroll--days' : ''}`}
    >
      <div
        className='event-schedule__grid'
        style={{
          gridTemplateColumns: `var(--schedule-time) ${columns}`,
          gridTemplateRows: rows,
        }}
      >
        {multi &&
          days.map((day) => (
            <div
              key={day}
              className='event-schedule__day'
              style={{ gridColumn: spanDay(day), gridRow: 1 }}
            >
              {formatDay(intl, day)}
            </div>
          ))}
        {times.map((time) => (
          <div
            key={time}
            className='event-schedule__time'
            style={{ gridColumn: 1, gridRow: `${rowOf(time)} / span 2` }}
          >
            {formatClock(intl, time)}
          </div>
        ))}
        {days.map((day) =>
          times.map((time) => {
            const here = checkpoints.get(`${day} ${time}`) ?? [];
            const bound = boundLabel(`${day} ${time}`);
            if (here.length === 0 && !bound) return null;
            return (
              <ul
                key={`${day} ${time}`}
                className='event-schedule__cell'
                style={{ gridColumn: spanDay(day), gridRow: rowOf(time) }}
                aria-label={multi ? formatDay(intl, day) : undefined}
              >
                {bound && <li className='event-schedule__bound'>{bound}</li>}
                {here.map((line) => (
                  <li key={line.id}>
                    <ScheduleEntry line={line} onPick={onPick} />
                  </li>
                ))}
              </ul>
            );
          }),
        )}
        {lines
          .filter((line) => line.end && days.includes(line.day))
          .map((line) => (
            <div
              key={line.id}
              className='event-schedule__span'
              style={{
                gridColumn:
                  (dayColumn.get(line.day) ?? 2) + (laneOf.get(line.id) ?? 0),
                gridRow: `${rowOf(line.start) + 1} / ${rowOf(line.end ?? line.start)}`,
              }}
              aria-label={multi ? formatDay(intl, line.day) : undefined}
            >
              <ScheduleEntry line={line} onPick={onPick} />
            </div>
          ))}
      </div>
    </div>
  );
};

const ScheduleEntry: React.FC<{
  line: ScheduleLine;
  onPick?: (line: ScheduleLine) => void;
}> = ({ line, onPick }) => {
  const intl = useIntl();
  const handleClick = useCallback(() => {
    onPick?.(line);
  }, [onPick, line]);
  const kind = kindOf(line);
  const body = (
    <>
      <span className='event-schedule__what'>{line.title}</span>
      {line.end && (
        <span className='event-schedule__until'>
          {intl.formatMessage(messages.until, {
            time: formatClock(intl, line.end),
          })}
        </span>
      )}
      {line.note && <span className='event-schedule__note'>{line.note}</span>}
    </>
  );
  const className =
    kind === 'activity'
      ? 'event-schedule__entry event-schedule__entry--activity'
      : 'event-schedule__checkpoint';
  if (!onPick) return <div className={className}>{body}</div>;
  return (
    <button
      type='button'
      className={`${className} event-schedule__pick`}
      onClick={handleClick}
    >
      {body}
    </button>
  );
};

// Add or change one line, in the shared composer: an Activity with when it
// starts and ends, or a Checkpoint with the one time it happens at.
const LineComposer: React.FC<{
  linesPath: string;
  own: boolean;
  kind: LineKind;
  line: ScheduleLine | null;
  defaultDay: string;
  onSaved: (schedule: Schedule) => void;
  onCancel: () => void;
}> = ({ linesPath, own, kind, line, defaultDay, onSaved, onCancel }) => {
  const intl = useIntl();
  const [confirmDialog, confirm] = useConfirmDialog();
  const [title, setTitle] = useState(line?.title ?? '');
  const [day, setDay] = useState(line?.day ?? defaultDay);
  const [start, setStart] = useState(line?.start ?? '10:00');
  const [end, setEnd] = useState(line?.end ?? '');
  const [note, setNote] = useState(line?.note ?? '');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleTitle = useCallback((e: React.ChangeEvent<HTMLInputElement>) => {
    setTitle(e.target.value);
  }, []);
  const handleDay = useCallback((e: React.ChangeEvent<HTMLInputElement>) => {
    setDay(e.target.value);
  }, []);
  const handleStart = useCallback((e: React.ChangeEvent<HTMLInputElement>) => {
    setStart(e.target.value);
  }, []);
  const handleEnd = useCallback((e: React.ChangeEvent<HTMLInputElement>) => {
    setEnd(e.target.value);
  }, []);
  const handleNote = useCallback((e: React.ChangeEvent<HTMLInputElement>) => {
    setNote(e.target.value);
  }, []);

  const send = useCallback(
    (request: () => Promise<{ data: Schedule }>) => {
      setBusy(true);
      setError(null);
      void (async () => {
        try {
          onSaved((await request()).data);
        } catch (e: unknown) {
          setError(failure(e));
          setBusy(false);
        }
      })();
    },
    [onSaved],
  );

  const activity = kind === 'activity';

  const handleSubmit = useCallback(() => {
    const params = {
      title: title.trim(),
      day,
      start,
      end: activity ? end : '',
      note: note.trim(),
    };
    send(() =>
      line
        ? api().patch<Schedule>(`${linesPath}/${line.id}`, params)
        : api().post<Schedule>(linesPath, params),
    );
  }, [title, day, start, end, activity, note, linesPath, line, send]);

  const handleRemove = useCallback(() => {
    if (!line) return;
    void (async () => {
      const ok = await confirm({
        title: intl.formatMessage(messages.removeTitle, { title: line.title }),
        confirmLabel: intl.formatMessage(messages.removeConfirm),
        destructive: true,
      });
      if (!ok) return;
      send(() => api().delete<Schedule>(`${linesPath}/${line.id}`));
    })();
  }, [line, confirm, intl, send, linesPath]);

  return (
    <ComposeShell
      korner='kalendar'
      label={intl.formatMessage(
        line
          ? messages.editLine
          : messages[activity ? 'activity' : 'checkpoint'],
      )}
      submitLabel={intl.formatMessage(messages.save)}
      submittingLabel={intl.formatMessage(messages.saving)}
      submitting={busy}
      canSubmit={!!title.trim() && !!day && !!start && (!activity || !!end)}
      onSubmit={handleSubmit}
      onCancel={onCancel}
      konnect={null}
    >
      <ComposeTitle
        value={title}
        onChange={handleTitle}
        placeholder={intl.formatMessage(messages.what)}
        aria-label={intl.formatMessage(messages.what)}
        maxLength={100}
        // eslint-disable-next-line jsx-a11y/no-autofocus
        autoFocus
      />
      <ComposeRow>
        <ComposeField label={intl.formatMessage(messages.day)}>
          <ComposeInput type='date' value={day} onChange={handleDay} />
        </ComposeField>
        <ComposeField
          label={intl.formatMessage(activity ? messages.starts : messages.at)}
        >
          <ComposeInput
            type='time'
            step={300}
            value={start}
            onChange={handleStart}
          />
        </ComposeField>
        {activity && (
          <ComposeField label={intl.formatMessage(messages.ends)}>
            <ComposeInput
              type='time'
              step={300}
              value={end}
              onChange={handleEnd}
            />
          </ComposeField>
        )}
      </ComposeRow>
      <ComposeField label={intl.formatMessage(messages.note)}>
        <ComposeInput
          value={note}
          onChange={handleNote}
          placeholder={intl.formatMessage(messages.notePlaceholder)}
          maxLength={280}
        />
      </ComposeField>
      <ComposeHint>
        {intl.formatMessage(own ? messages.hintOwn : messages.hint)}
      </ComposeHint>
      {error && <ComposeHint error>{error}</ComposeHint>}
      {line && (
        <KornerPill
          variant='destructive'
          label={intl.formatMessage(messages.remove)}
          onClick={handleRemove}
          disabled={busy}
        />
      )}
      {confirmDialog}
    </ComposeShell>
  );
};

// Add asks Activity or Checkpoint first, as Wachuneed's + asks Buy or Sell.
const KindStep: React.FC<{
  onPick: (kind: LineKind) => void;
  onCancel: () => void;
}> = ({ onPick, onCancel }) => {
  const intl = useIntl();
  const choices: KindChoice<LineKind>[] = [
    {
      key: 'activity',
      name: intl.formatMessage(messages.activity),
      glyph: <Icon id='hourglass' icon={HourglassIcon} />,
    },
    {
      key: 'checkpoint',
      name: intl.formatMessage(messages.checkpoint),
      glyph: <Icon id='flag' icon={FlagIcon} />,
    },
  ];
  return (
    <KindChooser
      korner='kalendar'
      label={intl.formatMessage(messages.newLine)}
      choices={choices}
      onPick={onPick}
      onCancel={onCancel}
    />
  );
};

// One event's schedule: the grid, and for whoever keeps it, Add and a tap
// on a line to change it. `schedule` and `onChange` are the caller's, so a
// page can know whether there is anything to show.
// `linesPath` is where its lines are added: an event's, or a projekt's own
// (no `startTime`, no event to frame it).
export const ScheduleBody: React.FC<{
  linesPath: string;
  startTime: string | null;
  endTime: string | null;
  schedule: Schedule;
  onChange: (schedule: Schedule) => void;
  showAdd?: boolean;
}> = ({
  linesPath,
  startTime,
  endTime,
  schedule,
  onChange,
  showAdd = true,
}) => {
  const intl = useIntl();
  // Adding: first which kind ('choose'), then that kind's composer.
  const [editing, setEditing] = useState<
    ScheduleLine | LineKind | 'choose' | null
  >(null);
  const days = useMemo(
    () => scheduleDays(startTime, endTime, schedule.lines),
    [startTime, endTime, schedule.lines],
  );

  const handleAdd = useCallback(() => {
    setEditing('choose');
  }, []);
  const handleCancel = useCallback(() => {
    setEditing(null);
  }, []);
  const handleSaved = useCallback(
    (next: Schedule) => {
      setEditing(null);
      onChange(next);
    },
    [onChange],
  );

  const line = typeof editing === 'object' ? editing : null;

  return (
    <>
      <ScheduleGrid
        days={days}
        lines={schedule.lines}
        startTime={startTime}
        endTime={endTime}
        onPick={schedule.can_edit ? setEditing : undefined}
      />
      {schedule.can_edit && showAdd && (
        <div className='event-schedule__actions'>
          <KornerPill
            icon={AddIcon}
            iconId='add'
            label={intl.formatMessage(messages.add)}
            onClick={handleAdd}
          />
        </div>
      )}
      {editing === 'choose' && (
        <KindStep onPick={setEditing} onCancel={handleCancel} />
      )}
      {editing && editing !== 'choose' && (
        <LineComposer
          linesPath={linesPath}
          own={!startTime}
          kind={line ? kindOf(line) : (editing as LineKind)}
          line={line}
          defaultDay={
            days[0] ?? dayKey(startTime ? new Date(startTime) : new Date())
          }
          onSaved={handleSaved}
          onCancel={handleCancel}
        />
      )}
    </>
  );
};

// Where the event page's Schedule section is, for its square.
export const EVENT_SCHEDULE_ID = 'event-schedule';

// The event page's Schedule section. Like a projekt's, it is a Konnect
// tile (Tal, 2026-12-15): nothing shows until it has lines, or until the
// host picks Schedule in Konnect (`turnedOn`) to start one.
export const EventSchedule: React.FC<{
  eventId: string;
  startTime: string;
  endTime: string | null;
  turnedOn: boolean;
  // Whether it shows, for the page's square that leads to it.
  onShown: (shown: boolean) => void;
}> = ({ eventId, startTime, endTime, turnedOn, onShown }) => {
  const intl = useIntl();
  const [schedule, setSchedule] = useState<Schedule | null>(null);

  useEffect(() => {
    let live = true;
    fetchSchedule(eventId)
      .then((data) => {
        if (live) setSchedule(data);
      })
      .catch(() => {
        if (live) setSchedule(null);
      });
    return () => {
      live = false;
    };
  }, [eventId]);

  const shown =
    !!schedule &&
    (schedule.lines.length > 0 || (turnedOn && schedule.can_edit));
  useEffect(() => {
    onShown(shown);
  }, [shown, onShown]);

  if (!schedule || !shown) return null;

  return (
    <section className='event-schedule' id={EVENT_SCHEDULE_ID}>
      <h3 className='korner-section-heading'>
        {intl.formatMessage(messages.title)}
      </h3>
      {schedule.projekt && (
        <p className='event-schedule__kept'>
          {intl.formatMessage(messages.keptBy, {
            projekt: (
              <Link key='projekt' to={projectPath(schedule.projekt)}>
                {schedule.projekt.title}
              </Link>
            ),
          })}
        </p>
      )}
      <ScheduleBody
        linesPath={`/api/v1/events/${eventId}/schedule/lines`}
        startTime={startTime}
        endTime={endTime}
        schedule={schedule}
        onChange={setSchedule}
      />
    </section>
  );
};
