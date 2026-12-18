import { useCallback, useState } from 'react';
import { createPortal } from 'react-dom';

import { useIntl, defineMessages } from 'react-intl';

import ShareIcon from '@/material-icons/400-24px/share.svg?react';
import { IconButton } from 'mastodon/components/icon_button';
import { ShareSheet } from 'mastodon/components/share_sheet';
import { stripHtmlToLine } from 'mastodon/utils/strip_html';

// Share in the top-right corner of a post on its own page, beside the time
// (Kommons "Share button", Tal 2026-12-17). Opens the Kronk share sheet, as
// the Ж menu's Share does, with the post's address. Portalled to the body,
// like the Ж menu's, so no ancestor transform traps the sheet.

const messages = defineMessages({
  share: { id: 'status.share', defaultMessage: 'Share' },
});

interface StatusShareButtonProps {
  status: {
    getIn: (path: string[]) => unknown;
    get: (key: string) => unknown;
  };
}

export const StatusShareButton: React.FC<StatusShareButtonProps> = ({
  status,
}) => {
  const intl = useIntl();
  const [open, setOpen] = useState(false);

  const handleOpen = useCallback(() => {
    setOpen(true);
  }, []);
  const handleClose = useCallback(() => {
    setOpen(false);
  }, []);

  const url = status.get('url') as string | undefined;
  if (!url) return null;

  const displayName = status.getIn(['account', 'display_name']) as
    | string
    | undefined;
  const name =
    displayName && displayName.length > 0
      ? displayName
      : (status.getIn(['account', 'username']) as string | undefined);

  return (
    <>
      <IconButton
        className='status__share'
        icon='share'
        iconComponent={ShareIcon}
        title={intl.formatMessage(messages.share)}
        onClick={handleOpen}
      />
      {open &&
        createPortal(
          <ShareSheet
            open
            onClose={handleClose}
            url={url}
            title={name ?? url}
            body={stripHtmlToLine(
              (status.get('content') as string | undefined) ?? '',
            )}
            author={{
              name,
              acct: status.getIn(['account', 'acct']) as string | undefined,
              avatar: status.getIn(['account', 'avatar']) as string | undefined,
            }}
          />,
          document.body,
        )}
    </>
  );
};
