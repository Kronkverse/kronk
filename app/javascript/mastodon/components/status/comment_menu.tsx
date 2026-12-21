import { useCallback, useMemo, useRef, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import classNames from 'classnames';

import Overlay from 'react-overlays/Overlay';

import MoreIcon from '@/material-icons/400-24px/more_horiz.svg?react';
import { DropdownSelector } from 'mastodon/components/dropdown_selector';
import type { SelectItem } from 'mastodon/components/dropdown_selector';
import { IconButton } from 'mastodon/components/icon_button';
import { useConfirmDialog } from 'mastodon/hooks/useConfirmDialog';

// A comment's ⋯ menu, on your own comments only (Kommons "Edit comment",
// Tal 2026-12-21): Edit, which turns the comment into a box in place, and
// Delete, after asking; one with replies stays as "This comment has been
// removed" so they keep their place. A comment is an item in a list, so it
// keeps its own menu rather than the Ж menu's Edit (docs/design.md). The
// shared menu
// (DropdownSelector, styled as the reach menu), as a checklist entry's.

const messages = defineMessages({
  menu: { id: 'status_replies.menu', defaultMessage: 'Comment options' },
  edit: { id: 'status_replies.edit', defaultMessage: 'Edit' },
  delete: { id: 'status_replies.delete', defaultMessage: 'Delete' },
  deleteTitle: {
    id: 'status_replies.delete_title',
    defaultMessage: 'Delete this comment?',
  },
  deleteKeepsReplies: {
    id: 'status_replies.delete_keeps_replies',
    defaultMessage:
      'It will show as removed, and the replies to it stay where they are.',
  },
});

const EDIT = 'edit';
const DELETE = 'delete';

export const CommentMenu: React.FC<{
  hasReplies: boolean;
  disabled?: boolean;
  onEdit: () => void;
  onDelete: () => void;
}> = ({ hasReplies, disabled, onEdit, onDelete }) => {
  const intl = useIntl();
  const button = useRef<HTMLButtonElement>(null);
  const [open, setOpen] = useState(false);
  const [confirmDialog, confirm] = useConfirmDialog();

  const items = useMemo<SelectItem[]>(
    () => [
      { value: EDIT, text: intl.formatMessage(messages.edit) },
      { value: DELETE, text: intl.formatMessage(messages.delete) },
    ],
    [intl],
  );

  const handleToggle = useCallback(() => {
    setOpen((was) => !was);
  }, []);
  const handleClose = useCallback(() => {
    setOpen(false);
    button.current?.focus();
  }, []);
  const handlePick = useCallback(
    (value: string) => {
      setOpen(false);
      if (value === EDIT) {
        onEdit();
        return;
      }
      void (async () => {
        const ok = await confirm({
          title: intl.formatMessage(messages.deleteTitle),
          message: hasReplies
            ? intl.formatMessage(messages.deleteKeepsReplies)
            : undefined,
          confirmLabel: intl.formatMessage(messages.delete),
          destructive: true,
        });
        if (ok) onDelete();
      })();
    },
    [onEdit, onDelete, confirm, intl, hasReplies],
  );

  return (
    <>
      <IconButton
        ref={button}
        className='status-replies__item__more'
        icon='more_horiz'
        iconComponent={MoreIcon}
        title={intl.formatMessage(messages.menu)}
        expanded={open}
        disabled={disabled}
        onClick={handleToggle}
      />
      <Overlay
        show={open}
        offset={[0, 4]}
        placement='bottom-end'
        onHide={handleClose}
        flip
        target={button.current}
        popperConfig={{ strategy: 'fixed' }}
      >
        {({ props, placement }) => (
          <div {...props} className='privacy-dropdown__overlay'>
            <div
              className={classNames(
                'dropdown-animation',
                'privacy-dropdown__dropdown',
                placement,
              )}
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
      {confirmDialog}
    </>
  );
};
