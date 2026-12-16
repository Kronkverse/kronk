import { defineMessages } from 'react-intl';

import { createAction } from '@reduxjs/toolkit';

import { AxiosError } from 'axios';
import type { AxiosResponse } from 'axios';

import type { Alert } from 'mastodon/models/alert';

interface ApiErrorResponse {
  error?: string;
}

const messages = defineMessages({
  unexpectedTitle: { id: 'alert.unexpected.title', defaultMessage: 'Oops!' },
  unexpectedMessage: {
    id: 'alert.unexpected.message',
    defaultMessage: 'An unexpected error occurred.',
  },
  unexpectedDetail: {
    id: 'alert.unexpected.detail',
    defaultMessage: 'An unexpected error occurred. ({detail})',
  },
  rateLimitedTitle: {
    id: 'alert.rate_limited.title',
    defaultMessage: 'Rate limited',
  },
  rateLimitedMessage: {
    id: 'alert.rate_limited.message',
    defaultMessage: 'Please retry after {retry_time, time, medium}.',
  },
  serverTitle: {
    id: 'alert.server_error.title',
    defaultMessage: 'Kronk is having a moment',
  },
  serverMessage: {
    id: 'alert.server_error.message',
    defaultMessage: 'The server didn’t answer. Try again shortly.',
  },
  uploadTooBigTitle: {
    id: 'alert.upload_too_big.title',
    defaultMessage: 'Too big to upload',
  },
  uploadTooBigMessage: {
    id: 'alert.upload_too_big.message',
    defaultMessage: 'That file is bigger than Kronk takes.',
  },
  uploadDroppedTitle: {
    id: 'alert.upload_dropped.title',
    defaultMessage: 'Upload didn’t finish',
  },
  uploadDroppedMessage: {
    id: 'alert.upload_dropped.message',
    defaultMessage:
      'The connection dropped while it was sending. Keep Kronk open until it’s sent, and try again.',
  },
});

const isMediaUpload = (error: AxiosError) =>
  !!error.config?.url?.match(/^\/api\/v[12]\/media/) &&
  ['post', 'put'].includes((error.config.method ?? '').toLowerCase());

const errorDetail = (error: unknown): string | null => {
  let detail: string;
  if (error instanceof AxiosError) {
    const method = (error.config?.method ?? '').toUpperCase();
    const url = (error.config?.url ?? '').split('?')[0];
    detail = [`${method} ${url}`.trim(), error.code ?? error.message]
      .filter(Boolean)
      .join(' · ');
  } else if (error instanceof Error) {
    detail = `${error.name}: ${error.message}`;
  } else if (typeof error === 'string') {
    detail = error;
  } else {
    return null;
  }
  return detail.length > 140 ? `${detail.slice(0, 139)}…` : detail;
};

export const dismissAlert = createAction<{ key: number }>('alerts/dismiss');

export const clearAlerts = createAction('alerts/clear');

export const showAlert = createAction<Omit<Alert, 'key'>>('alerts/show');

const ignoreAlert = createAction('alerts/ignore');

export const showAlertForError = (error: unknown, skipNotFound = false) => {
  if (error instanceof AxiosError && error.response) {
    const { status, statusText, headers } = error.response;
    const { data } = error.response as AxiosResponse<ApiErrorResponse>;

    // Skip these errors as they are reflected in the UI
    if (skipNotFound && (status === 404 || status === 410)) {
      return ignoreAlert();
    }

    if (status === 413) {
      return showAlert({
        title: messages.uploadTooBigTitle,
        message: messages.uploadTooBigMessage,
        error: true,
      });
    }

    // Rate limit errors
    if (status === 429 && headers['x-ratelimit-reset']) {
      return showAlert({
        title: messages.rateLimitedTitle,
        message: messages.rateLimitedMessage,
        values: {
          retry_time: new Date(headers['x-ratelimit-reset'] as string),
        },
        error: true,
      });
    }

    // Gateway and server failures (502 while the server restarts, etc.)
    // carry no useful body; a bare status code isn't something people read.
    if (status >= 500 && !data.error) {
      return showAlert({
        title: messages.serverTitle,
        message: messages.serverMessage,
        error: true,
      });
    }

    return showAlert({
      title: `${status}`,
      message: data.error ?? (statusText || messages.unexpectedMessage),
      error: true,
    });
  }

  // An aborted request, e.g. due to reloading the browser window, is not really an error
  // Nor is an upload the member cancelled from the phone's notification
  // (utils/background_upload).
  if (
    error instanceof AxiosError &&
    (error.code === AxiosError.ECONNABORTED ||
      error.code === AxiosError.ERR_CANCELED)
  ) {
    return ignoreAlert();
  }

  // A read that never reached the server, or whose answer never reached
  // the phone (ETIMEDOUT: a dropped mobile connection; on 2026-12-16 the
  // server answered the timed-out home feed in 3 s). On a phone this is
  // mostly the browser freezing the page in the background, or a weak
  // signal; the feed simply loads on the next try. Something the member
  // did (a post, a froth) still says it failed.
  if (
    error instanceof AxiosError &&
    (error.code === AxiosError.ERR_NETWORK ||
      error.code === AxiosError.ETIMEDOUT) &&
    (error.config?.method ?? 'get').toLowerCase() === 'get'
  ) {
    return ignoreAlert();
  }

  // An upload whose connection dropped, after api.ts has sent it again.
  if (
    error instanceof AxiosError &&
    error.code === AxiosError.ERR_NETWORK &&
    isMediaUpload(error)
  ) {
    return showAlert({
      title: messages.uploadDroppedTitle,
      message: messages.uploadDroppedMessage,
      error: true,
    });
  }

  console.error(error);

  // What failed, in a few words, so a screenshot of the toast says where to
  // look: a phone has no console to read (Tal, 2026-12-14).
  const detail = errorDetail(error);

  return showAlert({
    title: messages.unexpectedTitle,
    message: detail ? messages.unexpectedDetail : messages.unexpectedMessage,
    values: detail ? { detail } : undefined,
    error: true,
  });
};
