import type { ApiAudiencePeople } from 'mastodon/components/audience_people_panel';

import type { ApiAccountJSON } from './accounts';

// Reach ladder. Matches Film#visibility in the Ruby model. Krews are on
// top of it (`krews`, Kronk::KrewAudience).
export type FilmVisibility = 'public' | 'orbit' | 'mates' | 'self_only';

export interface ApiFilmJSON {
  id: string;
  // Its page's name in the address (Kronk::NamedLink).
  slug: string;
  title: string;
  description: string | null;
  visibility: FilmVisibility;
  video_url: string | null;
  is_owner: boolean;
  // The film's Status, for the reactions bar and comments; nil on films
  // whose Status was never minted.
  status_id: string | null;
  created_at: string;
  owner: ApiAccountJSON;
  // The Krews it is for, on top of its reach, named where you may see them.
  krews?: { id: string; name: string; slug?: string }[];
  // Who it is for or kept from by name; the owner's alone (edit form).
  audience_people?: ApiAudiencePeople | null;
}

export interface FilmSummaryJSON {
  id: string;
  // Its page's name in the address (Kronk::NamedLink).
  slug: string;
  title: string;
  visibility: FilmVisibility;
  video_url: string | null;
  owner_acct: string;
}
