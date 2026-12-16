import { AxiosError, AxiosHeaders } from 'axios';
import type { AxiosResponse } from 'axios';

import { showAlert, showAlertForError } from 'mastodon/actions/alerts';
import type { Alert } from 'mastodon/models/alert';

import { alertsReducer } from './alerts';

const axiosError = (
  status: number,
  data: unknown = '<html>Bad Gateway</html>',
) => {
  const response = {
    status,
    statusText: '',
    headers: {},
    data,
    config: { headers: new AxiosHeaders() },
  } as AxiosResponse;
  return new AxiosError(
    'Request failed',
    'ERR_BAD_RESPONSE',
    undefined,
    undefined,
    response,
  );
};

const run = (...actions: ReturnType<typeof showAlert>[]): Alert[] =>
  actions.reduce<Alert[]>((state, action) => alertsReducer(state, action), []);

describe('alertsReducer', () => {
  test('a burst of identical errors shows a single toast', () => {
    const burst = Array.from({ length: 20 }, () =>
      showAlertForError(axiosError(502)),
    ) as ReturnType<typeof showAlert>[];
    expect(run(...burst)).toHaveLength(1);
  });

  test('a new error replaces the one on screen', () => {
    const state = run(
      showAlertForError(axiosError(502)) as ReturnType<typeof showAlert>,
      showAlertForError(
        axiosError(422, { error: 'Validation failed' }),
      ) as ReturnType<typeof showAlert>,
    );
    expect(state).toHaveLength(1);
    expect(state[0]?.message).toBe('Validation failed');
  });

  test('non-error alerts still stack, but identical ones collapse', () => {
    const state = run(
      showAlert({ message: 'Link copied' }),
      showAlert({ message: 'Saved' }),
      showAlert({ message: 'Saved' }),
    );
    expect(state.map((a) => a.message)).toEqual(['Link copied', 'Saved']);
  });

  test('an error does not remove a non-error alert', () => {
    const state = run(
      showAlert({ message: 'Saved' }),
      showAlertForError(axiosError(502)) as ReturnType<typeof showAlert>,
    );
    expect(state).toHaveLength(2);
  });

  test('a server error with no body reads as words, not a status code', () => {
    const action = showAlertForError(axiosError(502)) as ReturnType<
      typeof showAlert
    >;
    expect(action.payload.title).toMatchObject({
      id: 'alert.server_error.title',
    });
  });

  const networkError = (method: string, url = '/api/v1/statuses') =>
    new AxiosError('Network Error', AxiosError.ERR_NETWORK, {
      method,
      url,
      headers: new AxiosHeaders(),
    });

  test('a read that never reached the server shows nothing', () => {
    expect(
      run(
        showAlertForError(networkError('get')) as ReturnType<typeof showAlert>,
      ),
    ).toHaveLength(0);
  });

  test('a read that timed out shows nothing', () => {
    const timedOut = new AxiosError('timeout', AxiosError.ETIMEDOUT, {
      method: 'get',
      url: '/api/v1/timelines/home',
      headers: new AxiosHeaders(),
    });
    expect(
      run(showAlertForError(timedOut) as ReturnType<typeof showAlert>),
    ).toHaveLength(0);
  });

  test('a write that never reached the server still says so', () => {
    expect(
      run(
        showAlertForError(networkError('post')) as ReturnType<typeof showAlert>,
      ),
    ).toHaveLength(1);
  });

  test('an upload whose connection dropped says so in words', () => {
    const action = showAlertForError(
      networkError('post', '/api/v2/media'),
    ) as ReturnType<typeof showAlert>;
    expect(action.payload.title).toMatchObject({
      id: 'alert.upload_dropped.title',
    });
  });

  test('a file the server refuses as too big says so', () => {
    const action = showAlertForError(
      axiosError(413, '<html>413 Request Entity Too Large</html>'),
    ) as ReturnType<typeof showAlert>;
    expect(action.payload.title).toMatchObject({
      id: 'alert.upload_too_big.title',
    });
  });

  test('an upload cancelled from the phone notification shows nothing', () => {
    expect(
      run(
        showAlertForError(
          new AxiosError('canceled', AxiosError.ERR_CANCELED),
        ) as ReturnType<typeof showAlert>,
      ),
    ).toHaveLength(0);
  });

  test('an unexpected error says what failed', () => {
    const [alert] = run(
      showAlertForError(
        new TypeError("Cannot read properties of undefined (reading 'id')"),
      ) as ReturnType<typeof showAlert>,
    );
    expect(alert?.values).toEqual({
      detail: "TypeError: Cannot read properties of undefined (reading 'id')",
    });
  });
});
