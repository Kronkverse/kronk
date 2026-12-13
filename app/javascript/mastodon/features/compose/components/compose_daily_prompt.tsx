import { useCallback, useEffect, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import CloseIcon from '@/material-icons/400-24px/close.svg?react';
import KuestionIcon from '@/material-icons/400-24px/kuestion.svg?react';
import { answerDailyPrompt } from 'mastodon/actions/compose';
import { openModal } from 'mastodon/actions/modal';
import api from 'mastodon/api';
import { apiGetKuestionsDailyPrompt } from 'mastodon/api/kuestions';
import { Icon } from 'mastodon/components/icon';
import { IconButton } from 'mastodon/components/icon_button';
import { useKorner } from 'mastodon/hooks/useKorner';
import { useAppDispatch, useAppSelector } from 'mastodon/store';

const messages = defineMessages({
  open: {
    id: 'compose.daily_prompt.open',
    defaultMessage: "Today's Kuestion",
  },
  answer: { id: 'compose.daily_prompt.answer', defaultMessage: 'Answer' },
  close: { id: 'compose.daily_prompt.close', defaultMessage: 'Close' },
  stop: {
    id: 'compose.daily_prompt.stop',
    defaultMessage: 'Post it as an ordinary post',
  },
});

interface SettingsPayload {
  values: Record<string, unknown>;
}

// Today's prompt and the viewer's "Daily prompt in my post box" setting,
// fetched once per page load and day, so opening the composer again
// doesn't refetch.
let cached: { date: string; prompt: string | null } | null = null;

const today = () => new Date().toDateString();

const loadPrompt = async (): Promise<string | null> => {
  if (cached?.date === today()) return cached.prompt;

  const [prompt, settings] = await Promise.all([
    apiGetKuestionsDailyPrompt(),
    api().get<SettingsPayload>('/api/v1/korners/kuestions/settings'),
  ]);
  const on = settings.data.values.daily_prompt_in_post_box !== false;

  cached = { date: today(), prompt: on ? prompt.prompt : null };
  return cached.prompt;
};

// Kuestions' daily prompt in the post box's top bar, between who's posting
// and the reach picker: just the Kuestions icon, so a long prompt never
// crowds the row. Tapping it opens the prompt in a popup to read, with
// Answer and Close. Only on a fresh post (not a comment or an edit), only
// while the viewer is tuned in to Kuestions, and not while the post is
// already answering it.
export const ComposeDailyPrompt: React.FC = () => {
  const intl = useIntl();
  const dispatch = useAppDispatch();
  const tunedIn = useKorner('kuestions')?.tuned_in === true;
  const fresh = useAppSelector(
    (state) =>
      state.compose.get('in_reply_to') === null &&
      state.compose.get('id') === null,
  );
  const answering = useAppSelector(
    (state) => state.compose.get('daily_prompt') !== null,
  );
  const [prompt, setPrompt] = useState<string | null>(null);

  useEffect(() => {
    if (!tunedIn) return;

    let cancelled = false;
    loadPrompt()
      .then((p) => {
        if (!cancelled) setPrompt(p);
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [tunedIn]);

  const handleClick = useCallback(() => {
    if (!prompt) return;

    dispatch(
      openModal({
        modalType: 'CONFIRM',
        modalProps: {
          title: intl.formatMessage(messages.open),
          message: prompt,
          confirm: intl.formatMessage(messages.answer),
          cancel: intl.formatMessage(messages.close),
          onConfirm: () => dispatch(answerDailyPrompt(prompt)),
        },
      }),
    );
  }, [dispatch, intl, prompt]);

  if (!tunedIn || !fresh || !prompt || answering) return null;

  const label = intl.formatMessage(messages.open);

  return (
    <button
      type='button'
      className='compose-form__daily-prompt'
      onClick={handleClick}
      title={label}
      aria-label={label}
    >
      <Icon id='kuestion' icon={KuestionIcon} />
    </button>
  );
};

// While the post answers today's Kuestion, the prompt heads the post box
// where "What is on your mind?" would be, and the answer is written under
// it. The x makes it an ordinary post again and keeps what has been written.
export const ComposeDailyHeading: React.FC = () => {
  const intl = useIntl();
  const dispatch = useAppDispatch();
  const prompt = useAppSelector(
    (state) => state.compose.get('daily_prompt') as string | null,
  );

  const handleStop = useCallback(() => {
    dispatch(answerDailyPrompt(null));
  }, [dispatch]);

  if (!prompt) return null;

  return (
    <div className='compose-form__daily-heading'>
      <Icon id='kuestion' icon={KuestionIcon} />
      <h3 className='compose-form__daily-heading__text'>{prompt}</h3>
      <IconButton
        icon='close'
        iconComponent={CloseIcon}
        title={intl.formatMessage(messages.stop)}
        onClick={handleStop}
      />
    </div>
  );
};
