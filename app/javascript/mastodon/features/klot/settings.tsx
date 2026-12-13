import { useCallback, useEffect, useState } from 'react';

import { defineMessages, useIntl, FormattedMessage } from 'react-intl';

import {
  apiClearKlotData,
  apiDeleteKlotViewer,
  apiGetKlotSelf,
  apiGetKlotViewers,
} from 'mastodon/api/klot';
import type { ApiKlotSelfJSON, ApiKlotViewerJSON } from 'mastodon/api/klot';
import { SettingsSection } from 'mastodon/features/settings/section';
import { useConfirmThen } from 'mastodon/hooks/useConfirmDialog';

// Your sacred moon's settings, drawn inside Inflow's settings page
// (/hub/inflow/settings, features/inflow/settings.tsx) under Inflow's own.
// Klot was its own korner until it folded into Inflow (decisions.md,
// 2026-12-09). What the log says about your cycle (it is worked out, not
// typed in), who you share your phase with, and a "clear everything"
// danger action that My cycle doesn't need to surface.
//
// Wired to the Klot-native endpoints (/api/v1/klot/self, viewers) so
// values land in CycleProfile / PhaseShare, NOT the framework-level
// UserKornerSetting.

const messages = defineMessages({
  loading: { id: 'klot.loading', defaultMessage: 'Loading…' },
  cycleTitle: { id: 'klot.settings.cycle_title', defaultMessage: 'Your cycle' },
  cycleLead: {
    id: 'klot.settings.cycle_lead',
    defaultMessage:
      'Your sacred moon works these out from the periods you log, so there is nothing to type in. To change them, correct your log in My cycle.',
  },
  cycleKnown: {
    id: 'klot.settings.cycle_known',
    defaultMessage:
      '{days}-day cycle, from {count, plural, one {# cycle} other {# cycles}} logged.',
  },
  cycleUnknown: {
    id: 'klot.settings.cycle_unknown',
    defaultMessage:
      'Going by a typical {days} days until a second period is logged.',
  },
  periodKnown: {
    id: 'klot.settings.period_known',
    defaultMessage: '{days}-day period, from the ones you have ended.',
  },
  periodUnknown: {
    id: 'klot.settings.period_unknown',
    defaultMessage:
      'Going by a typical {days}-day period until you log when one ends.',
  },
  sharedTitle: {
    id: 'klot.settings.shared_title',
    defaultMessage: 'Sharing your phase with',
  },
  sharedLead: {
    id: 'klot.settings.shared_lead',
    defaultMessage:
      'Only these people can see your phase. They see a moon and a phase name — never your log, dates, or notes. Revoke at any time.',
  },
  noViewers: {
    id: 'klot.settings.no_viewers',
    defaultMessage: "You haven't shared with anyone.",
  },
  removeViewer: {
    id: 'klot.shared.remove',
    defaultMessage: 'Stop sharing',
  },
  addViewerHint: {
    id: 'klot.settings.add_viewer_hint',
    defaultMessage:
      'To share with someone new, use Share with a Mate under Shared with, in My cycle.',
  },
  sovereigntyTitle: {
    id: 'klot.settings.sovereignty_title',
    defaultMessage: 'Sovereignty',
  },
  sovereigntyBody: {
    id: 'klot.settings.sovereignty_body',
    defaultMessage:
      'Your cycle data lives on your account. It never federates and Kronk never shares your log — recipients only see the phase you allow, nothing beneath it. If you leave, so does your cycle.',
  },
  dangerTitle: {
    id: 'klot.settings.danger_title',
    defaultMessage: 'Danger zone',
  },
  dangerLead: {
    id: 'klot.settings.danger_lead',
    defaultMessage:
      'Delete every period you have logged and everything written on any day: bleeding, symptoms and notes. Your share list stays. This cannot be undone.',
  },
  clearLogs: {
    id: 'klot.settings.clear_logs',
    defaultMessage: 'Clear everything I have logged',
  },
  clearLogsConfirm: {
    id: 'klot.settings.clear_logs_confirm',
    defaultMessage:
      'Delete every period, symptom and note you have logged in your sacred moon?',
  },
  clearing: {
    id: 'klot.settings.clearing',
    defaultMessage: 'Clearing…',
  },
});

export const SacredMoonSettings: React.FC = () => {
  const intl = useIntl();
  const [confirmDialog, confirmThen] = useConfirmThen();
  const [self, setSelf] = useState<ApiKlotSelfJSON | null>(null);
  const [viewers, setViewers] = useState<ApiKlotViewerJSON[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [clearing, setClearing] = useState(false);

  const load = useCallback(async () => {
    try {
      const [selfRes, viewersRes] = await Promise.all([
        apiGetKlotSelf(),
        apiGetKlotViewers(),
      ]);
      setSelf(selfRes);
      setViewers(viewersRes);
    } catch (e: unknown) {
      setError(e instanceof Error ? e.message : String(e));
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  const handleRemoveViewer = useCallback<
    React.MouseEventHandler<HTMLButtonElement>
  >((e) => {
    const accountId = e.currentTarget.dataset.accountId;
    if (!accountId) return;
    void (async () => {
      try {
        await apiDeleteKlotViewer(accountId);
        setViewers((prev) => prev.filter((v) => v.account_id !== accountId));
      } catch (err: unknown) {
        setError(err instanceof Error ? err.message : String(err));
      }
    })();
  }, []);

  const handleClearLogs = useCallback(() => {
    // Native confirm — good enough for a destructive one-off; a modal
    // can replace it if this action grows other flows.
    confirmThen(intl.formatMessage(messages.clearLogsConfirm), 'clear', () => {
      setClearing(true);
      void (async () => {
        try {
          setSelf(await apiClearKlotData());
        } catch (err: unknown) {
          setError(err instanceof Error ? err.message : String(err));
        } finally {
          setClearing(false);
        }
      })();
    });
  }, [intl, confirmThen]);

  if (!self) {
    return (
      <p className='klot__loading'>
        {error ?? intl.formatMessage(messages.loading)}
      </p>
    );
  }

  return (
    <div className='klot klot-settings'>
      {confirmDialog}

      <SettingsSection
        heading={<FormattedMessage {...messages.cycleTitle} />}
        hint={<FormattedMessage {...messages.cycleLead} />}
      >
        <p className='klot-card__lead'>
          <FormattedMessage
            {...(self.cycle_known
              ? messages.cycleKnown
              : messages.cycleUnknown)}
            values={{ days: self.cycle_length, count: self.cycles_logged }}
          />
        </p>
        <p className='klot-card__lead'>
          <FormattedMessage
            {...(self.period_known
              ? messages.periodKnown
              : messages.periodUnknown)}
            values={{ days: self.period_length }}
          />
        </p>
      </SettingsSection>

      <SettingsSection
        heading={<FormattedMessage {...messages.sharedTitle} />}
        hint={<FormattedMessage {...messages.sharedLead} />}
      >
        {viewers.length === 0 ? (
          <div className='klot-card__empty'>
            <FormattedMessage {...messages.noViewers} />
          </div>
        ) : (
          <ul className='klot-card__viewers'>
            {viewers.map((v) => (
              <li key={v.account_id} className='klot-card__viewer'>
                <span
                  className='klot-card__viewer-avatar'
                  aria-hidden='true'
                  data-initial={v.name.charAt(0).toUpperCase()}
                >
                  {v.name.charAt(0).toUpperCase()}
                </span>
                <span className='klot-card__viewer-identity'>
                  <span className='klot-card__viewer-name'>{v.name}</span>
                  <span className='klot-card__viewer-handle'>@{v.handle}</span>
                </span>
                <button
                  type='button'
                  data-account-id={v.account_id}
                  onClick={handleRemoveViewer}
                  aria-label={intl.formatMessage(messages.removeViewer)}
                  className='klot-card__viewer-remove'
                >
                  ×
                </button>
              </li>
            ))}
          </ul>
        )}
        <p className='klot-card__hint'>
          <FormattedMessage {...messages.addViewerHint} />
        </p>
      </SettingsSection>

      <SettingsSection
        heading={<FormattedMessage {...messages.sovereigntyTitle} />}
        hint={<FormattedMessage {...messages.sovereigntyBody} />}
      />

      <SettingsSection
        variant='danger'
        heading={<FormattedMessage {...messages.dangerTitle} />}
        hint={<FormattedMessage {...messages.dangerLead} />}
      >
        <button
          type='button'
          onClick={handleClearLogs}
          className='klot-card__log-btn klot-card__log-btn--danger'
          disabled={clearing}
        >
          {clearing ? (
            <FormattedMessage {...messages.clearing} />
          ) : (
            <FormattedMessage {...messages.clearLogs} />
          )}
        </button>
      </SettingsSection>

      {error && <p className='klot__error'>{error}</p>}
    </div>
  );
};
