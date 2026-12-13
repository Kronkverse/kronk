import { useCallback, useEffect, useState } from 'react';

import { FormattedMessage } from 'react-intl';

import api from 'mastodon/api';
import { SettingsSection } from 'mastodon/features/settings/section';

interface Link {
  configured: boolean;
  linked: boolean;
  login: string | null;
}

// How the trip to GitHub ended, from `?github=` on the way back
// (Auth::GithubLinksController).
const outcome = () => new URLSearchParams(window.location.search).get('github');

// Connect GitHub (docs/spaces/kommons.md, GitHub). Building a proposal is a
// pull request, and Kronk can only tell whose it is when their GitHub is
// connected. Renders nothing where the server has no GitHub app set up.
export const GithubLink: React.FC = () => {
  const [link, setLink] = useState<Link | null>(null);

  useEffect(() => {
    let cancelled = false;
    api()
      .get<Link>('/api/v1/kommons/github_link')
      .then((res) => {
        if (!cancelled) setLink(res.data);
        return res;
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, []);

  const handleDisconnect = useCallback(() => {
    api()
      .delete<Link>('/api/v1/kommons/github_link')
      .then((res) => {
        setLink(res.data);
        return res;
      })
      .catch(() => undefined);
  }, []);

  if (!link?.configured) return null;

  const result = outcome();

  return (
    <SettingsSection
      heading={
        <FormattedMessage
          id='kommons.settings.github_title'
          defaultMessage='Building'
        />
      }
      hint={
        <FormattedMessage
          id='kommons.settings.github_lead'
          defaultMessage='Building a proposal earns ₭oin only when your GitHub is connected, so Kronk knows the work is yours.'
        />
      }
    >
      <p className='kommons-settings__staked-detail'>
        {link.linked ? (
          <>
            <FormattedMessage
              id='kommons.settings.github_connected'
              defaultMessage='Connected as @{login}.'
              values={{ login: link.login }}
            />{' '}
            <button
              type='button'
              className='kommons-detail__link-btn'
              onClick={handleDisconnect}
            >
              <FormattedMessage
                id='kommons.settings.github_disconnect'
                defaultMessage='Disconnect'
              />
            </button>
          </>
        ) : (
          <a className='kommons-detail__link-btn' href='/auth/github_link'>
            <FormattedMessage
              id='kommons.settings.github_connect'
              defaultMessage='Connect GitHub'
            />
          </a>
        )}
      </p>
      {!link.linked && result === 'taken' && (
        <p className='kommons-form__error'>
          <FormattedMessage
            id='kommons.settings.github_taken'
            defaultMessage='That GitHub account is already connected to another member.'
          />
        </p>
      )}
      {!link.linked && result === 'failed' && (
        <p className='kommons-form__error'>
          <FormattedMessage
            id='kommons.settings.github_failed'
            defaultMessage='Couldn’t connect GitHub. Try again.'
          />
        </p>
      )}
    </SettingsSection>
  );
};
