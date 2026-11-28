import { useCallback, useMemo, useRef, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import Overlay from 'react-overlays/Overlay';

import CheckIcon from '@/material-icons/400-24px/check.svg?react';
import PersonIcon from '@/material-icons/400-24px/person.svg?react';
import { apiFtdInviteGang } from 'mastodon/api/freethedream';
import type { FtdProject } from 'mastodon/api_types/freethedream';
import { DropdownSelector } from 'mastodon/components/dropdown_selector';
import type { SelectItem } from 'mastodon/components/dropdown_selector';
import { KornerPill } from 'mastodon/components/korner_pill';

import { act } from './act';

// Ask someone in the projekt into this Komponent (Kommons "Invite people",
// 2026-11-28). They get a Nudge and join it themselves, or don't (Tal:
// "Nudge, they choose"). Only people in the projekt who haven't joined are
// offered; someone outside the Krew is invited to the Krew first.

const messages = defineMessages({
  invite: { id: 'freethedream.gang.invite', defaultMessage: 'Invite' },
  inviteAria: {
    id: 'freethedream.gang.invite_aria',
    defaultMessage: 'Ask someone in the projekt into {title}',
  },
  invited: {
    id: 'freethedream.gang.invited',
    defaultMessage: 'Asked {name}. They join if they want to.',
  },
});

export const GangInvite: React.FC<{ project: FtdProject }> = ({ project }) => {
  const intl = useIntl();
  const anchor = useRef<HTMLSpanElement>(null);
  const [open, setOpen] = useState(false);
  const [asked, setAsked] = useState<Set<string>>(() => new Set());
  const [note, setNote] = useState<string | null>(null);

  const people = useMemo(() => {
    const joined = new Set(project.gang_member_ids);
    return project.members.filter((m) => !joined.has(m.id));
  }, [project.members, project.gang_member_ids]);

  const items = useMemo<SelectItem[]>(
    () =>
      people.map((m) => ({
        value: m.id,
        text: m.display_name || m.acct,
        icon: asked.has(m.id) ? 'check' : 'person',
        iconComponent: asked.has(m.id) ? CheckIcon : PersonIcon,
      })),
    [people, asked],
  );

  const handleToggle = useCallback(() => {
    setOpen((was) => !was);
  }, []);

  const handleClose = useCallback(() => {
    setOpen(false);
  }, []);

  const handlePick = useCallback(
    (accountId: string) => {
      setOpen(false);
      const person = people.find((m) => m.id === accountId);
      void act(
        apiFtdInviteGang(project.id, [accountId]).then(() => {
          setAsked((was) => new Set(was).add(accountId));
          setNote(
            intl.formatMessage(messages.invited, {
              name: person ? person.display_name || person.acct : '',
            }),
          );
          return undefined;
        }),
      );
    },
    [project.id, people, intl],
  );

  if (!project.can.invite_gang || people.length === 0) return null;

  return (
    <>
      <span ref={anchor}>
        <KornerPill
          label={intl.formatMessage(messages.invite)}
          ariaLabel={intl.formatMessage(messages.inviteAria, {
            title: project.title,
          })}
          onClick={handleToggle}
        />
      </span>
      <Overlay
        show={open}
        offset={[0, 4]}
        placement='bottom'
        onHide={handleClose}
        flip
        target={anchor.current}
        popperConfig={{ strategy: 'fixed' }}
      >
        {({ props, placement }) => (
          <div {...props} className='privacy-dropdown__overlay'>
            <div
              className={`dropdown-animation privacy-dropdown__dropdown freethedream-checklist__menu ${placement}`}
            >
              <DropdownSelector
                items={items}
                value=''
                onClose={handleClose}
                onChange={handlePick}
                classNamePrefix='privacy-dropdown'
              />
            </div>
          </div>
        )}
      </Overlay>
      {note && (
        <span className='freethedream__quiet' role='status'>
          {note}
        </span>
      )}
    </>
  );
};
