import { useCallback, useEffect, useMemo, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Link } from 'react-router-dom';

import {
  apiAcceptMapKustodian,
  apiGetMapKustodians,
  apiInviteMapKustodian,
  apiRemoveMapKustodian,
} from 'mastodon/api/map_places';
import type { ApiMapKustodianJSON } from 'mastodon/api/map_places';
import type { ApiAccountJSON } from 'mastodon/api_types/accounts';
import { KornerActionBar } from 'mastodon/components/korner_action_bar';
import { KornerPill } from 'mastodon/components/korner_pill';
import { MatePicker } from 'mastodon/features/nudges_messenger/mate_picker';
import { useConfirmThen } from 'mastodon/hooks/useConfirmDialog';
import { me } from 'mastodon/initial_state';

// Who looks after a Place (decisions.md, 2026-12-22, for Sites;
// docs/spaces/map.md, Kustodians): its maker first, then whoever a
// Kustodian invites and who says yes. A Kustodian invites a Mate (the
// shared Mate picker) and takes back an invite not yet taken up; anyone
// steps down themselves, but never the last. Someone invited says yes or
// no here.

const messages = defineMessages({
  title: { id: 'map.kustodians.title', defaultMessage: 'Kustodians' },
  invited: { id: 'map.kustodians.invited', defaultMessage: 'invited' },
  invite: { id: 'map.kustodians.invite', defaultMessage: 'Invite a Kustodian' },
  pickerTitle: {
    id: 'map.kustodians.picker_title',
    defaultMessage: 'Look after this place with',
  },
  already: { id: 'map.kustodians.already', defaultMessage: 'Asked' },
  takeBack: { id: 'map.kustodians.take_back', defaultMessage: 'Take back' },
  stepDown: { id: 'map.kustodians.step_down', defaultMessage: 'Step down' },
  stepDownConfirm: {
    id: 'map.kustodians.step_down_confirm',
    defaultMessage: "Step down? You'll no longer look after this place.",
  },
  asked: {
    id: 'map.kustodians.asked',
    defaultMessage: "You've been asked to look after this place.",
  },
  accept: { id: 'map.kustodians.accept', defaultMessage: 'Look after it' },
  decline: { id: 'map.kustodians.decline', defaultMessage: 'No thanks' },
  last: {
    id: 'map.kustodians.last',
    defaultMessage: 'Invite someone to look after it before you step down.',
  },
});

export const Kustodians: React.FC<{
  placeId: string;
  // You look after it.
  isKustodian: boolean;
  // You've been asked and haven't said yet.
  invited: boolean;
  // Your answer changed what you can do here: the page reloads the Place.
  onChanged: () => void;
}> = ({ placeId, isKustodian, invited, onChanged }) => {
  const intl = useIntl();
  const [confirmDialog, confirmThen] = useConfirmThen();
  const [rows, setRows] = useState<ApiMapKustodianJSON[]>([]);
  const [picking, setPicking] = useState(false);

  const load = useCallback(() => {
    apiGetMapKustodians(placeId)
      .then(setRows)
      .catch(() => undefined);
  }, [placeId]);
  useEffect(load, [load]);

  const accepted = rows.filter((row) => row.accepted);
  const asked = useMemo(
    () => new Set(rows.map((row) => row.account.id)),
    [rows],
  );

  const openPicker = useCallback(() => {
    setPicking(true);
  }, []);
  const closePicker = useCallback(() => {
    setPicking(false);
  }, []);
  const handlePick = useCallback(
    async (account: ApiAccountJSON) => {
      await apiInviteMapKustodian(placeId, account.id);
      load();
    },
    [placeId, load],
  );
  const doneLabel = useCallback(
    (account: ApiAccountJSON) =>
      asked.has(account.id) ? intl.formatMessage(messages.already) : null,
    [asked, intl],
  );

  const remove = useCallback(
    (accountId: string) => {
      void apiRemoveMapKustodian(placeId, accountId).then(() => {
        load();
        if (accountId === me) onChanged();
        return undefined;
      });
    },
    [placeId, load, onChanged],
  );
  const stepDown = useCallback(() => {
    const self = me;
    if (!self) return;
    confirmThen(intl.formatMessage(messages.stepDownConfirm), 'leave', () => {
      remove(self);
    });
  }, [confirmThen, intl, remove]);
  // Saying yes changes both the list and what you can do on the page.
  const accept = useCallback(() => {
    void apiAcceptMapKustodian(placeId).then(() => {
      load();
      onChanged();
      return undefined;
    });
  }, [placeId, load, onChanged]);
  const decline = useCallback(() => {
    if (me) remove(me);
  }, [remove]);

  return (
    <section className='map-kustodians'>
      <h3 className='korner-section-heading'>
        {intl.formatMessage(messages.title)}
      </h3>

      {invited && (
        <div className='map-kustodians__asked'>
          <p>{intl.formatMessage(messages.asked)}</p>
          <KornerActionBar>
            <KornerPill
              variant='primary'
              label={intl.formatMessage(messages.accept)}
              onClick={accept}
            />
            <KornerPill
              label={intl.formatMessage(messages.decline)}
              onClick={decline}
            />
          </KornerActionBar>
        </div>
      )}

      <ul className='map-kustodians__list'>
        {rows.map((row) => (
          <KustodianRow
            key={row.account.id}
            row={row}
            canTakeBack={isKustodian && !row.accepted}
            onTakeBack={remove}
          />
        ))}
      </ul>

      {isKustodian && (
        <KornerActionBar>
          <KornerPill
            label={intl.formatMessage(messages.invite)}
            onClick={openPicker}
          />
          {accepted.length > 1 ? (
            <KornerPill
              label={intl.formatMessage(messages.stepDown)}
              onClick={stepDown}
            />
          ) : (
            <span className='map-kustodians__hint'>
              {intl.formatMessage(messages.last)}
            </span>
          )}
        </KornerActionBar>
      )}

      {picking && (
        <MatePicker
          title={intl.formatMessage(messages.pickerTitle)}
          onPick={handlePick}
          doneLabel={doneLabel}
          onClose={closePicker}
        />
      )}
      {confirmDialog}
    </section>
  );
};

const KustodianRow: React.FC<{
  row: ApiMapKustodianJSON;
  canTakeBack: boolean;
  onTakeBack: (accountId: string) => void;
}> = ({ row, canTakeBack, onTakeBack }) => {
  const intl = useIntl();
  const handleTakeBack = useCallback(() => {
    onTakeBack(row.account.id);
  }, [onTakeBack, row.account.id]);

  return (
    <li className='map-kustodians__row'>
      <Link to={`/@${row.account.acct}`} className='map-kustodians__who'>
        <img src={row.account.avatar} alt='' />
        <span>{row.account.display_name || row.account.username}</span>
      </Link>
      {!row.accepted && (
        <span className='map-kustodians__invited'>
          {intl.formatMessage(messages.invited)}
        </span>
      )}
      {canTakeBack && (
        <button
          type='button'
          className='map-kustodians__take-back'
          onClick={handleTakeBack}
        >
          {intl.formatMessage(messages.takeBack)}
        </button>
      )}
    </li>
  );
};
