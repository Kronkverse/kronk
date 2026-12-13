import type { ApiAudiencePeople } from 'mastodon/components/audience_people_panel';

import type { ApiAccountJSON } from './accounts';

export type KarVisibility = 'public' | 'orbit' | 'mates' | 'self_only';

export interface KarLocation {
  lat?: number;
  lng?: number;
  label?: string;
}

export interface ApiKarPhotoJSON {
  id: string;
  caption: string | null;
  position: number;
  url: string | null;
  created_at: string;
}

export interface ApiKarJSON {
  id: string;
  // Its page's name in the address (Kronk::NamedLink).
  slug: string;
  title: string;
  description: string | null;
  year: number;
  make: string;
  model: string;
  visibility: KarVisibility;
  photo_count: number;
  cover_url: string | null;
  is_owner: boolean;
  created_at: string;
  owner: ApiAccountJSON;
  photos: ApiKarPhotoJSON[];
  location: KarLocation | null;
  // The Place it is Konnected to, if any (left out of lists). Its card in
  // Konnected then says where the kar is.
  place_id?: string | null;
  // The Krews it is for, on top of its reach, named where you may see them.
  krews?: { id: string; name: string; slug?: string }[];
  // Who it is for or kept from by name; the owner's alone (edit form).
  audience_people?: ApiAudiencePeople | null;
}

export interface KarSummaryJSON {
  id: string;
  // Its page's name in the address (Kronk::NamedLink).
  slug: string;
  title: string;
  year: number;
  make: string;
  model: string;
  visibility: KarVisibility;
  photo_count: number;
  cover_url: string | null;
  owner_acct: string;
  location_label: string | null;
}
