import {
  apiRequest,
  apiRequestGet,
  apiRequestPost,
  apiRequestPut,
  apiRequestDelete,
} from 'mastodon/api';
import type { ApiAccountJSON } from 'mastodon/api_types/accounts';
import type { AudiencePeople } from 'mastodon/components/audience_people_panel';
import { audiencePeopleParams } from 'mastodon/components/audience_people_panel';
import type { PeopleRowPerson } from 'mastodon/components/people_row';

// The Krews a film, kar, kronikle or art piece is for, on top of its reach,
// sent top level beside the record's own params as albums send theirs
// (KrewAudienceParams on the server): left out, the record's Krews stay as
// they are; an empty list removes them. Its people let in or kept out
// (Kronk::PeopleAudience) go the same way, by the names a post takes.
export const withAudienceKrews = (
  body: Record<string, unknown>,
  krewIds?: string[],
  people?: AudiencePeople,
) => ({
  ...body,
  ...(krewIds ? { krew_ids: krewIds } : {}),
  ...(people ? audiencePeopleParams(people) : {}),
});

export type KrewAccess =
  | 'open'
  | 'approval'
  | 'invite_only'
  | 'requirement_gated';
export type KrewKornerSlug =
  | 'booth'
  | 'huddle'
  | 'kalendar'
  | 'kommons'
  | 'map'
  | 'albutts'
  | 'kuestions'
  | 'nudges'
  | 'art'
  | 'cinema'
  | 'kronikles';

// The spaces that can show a Krew's own things on its page (decisions.md,
// 2026-10-18). Only these are offered when gathering a Krew or adding a
// space; the rest of KrewKorner::KORNERS join as each gets a Krew part.
// `nudges` is the Krew's chat: a Krew has one once it is Konnected
// (decisions.md, 2026-10-31). `kuestions` is the Krew's own Kuestions
// (decisions.md, 2026-11-08).
export const KREW_PAGE_SPACES: KrewKornerSlug[] = [
  'albutts',
  'kalendar',
  'nudges',
  'kuestions',
  // The works, as a Krew's Gallery, Films, Music and Stories (the Konnect
  // grid, decisions.md 2026-11-08).
  'art',
  'cinema',
  'booth',
  'kronikles',
];

// The sections of a Krew's page in their default order, which its members
// can rearrange (`section_order`): each space with a section, then its
// projekts, Kuestions, chat (`nudges`) and Kuddles.
export const KREW_SECTION_ORDER: readonly string[] = [
  'albutts',
  'kalendar',
  'art',
  'cinema',
  'booth',
  'kronikles',
  'projekts',
  'kuestions',
  'nudges',
  'kuddles',
];

const KREW_KORNER_SLUGS: readonly string[] = [
  'booth',
  'huddle',
  'kalendar',
  'kommons',
  'map',
  'albutts',
  'kuestions',
  'nudges',
  'art',
  'cinema',
  'kronikles',
];

export const isKrewKornerSlug = (slug: string): slug is KrewKornerSlug =>
  KREW_KORNER_SLUGS.includes(slug);

export interface ApiKrewRequirementJSON {
  id: string;
  kind: 'attending_event' | 'located_in' | 'vouched_by_member';
  event_id?: string;
  // The event's title and start, present only when the viewer can see it.
  event?: { title: string | null; starts_at: string | null };
  region?: string;
  vouch_params?: Record<string, unknown>;
}

export interface ApiKrewJSON {
  id: string;
  slug: string;
  name: string;
  description: string | null;
  access: KrewAccess;
  listed: boolean;
  discoverable: boolean;
  governance_framework: string;
  governance_threshold: number | null;
  archived: boolean;
  member_count: number;
  seeder_count: number;
  viewer_role: 'seeder' | 'member' | null;
  // The viewer has asked to join an `approval` Krew and is waiting.
  viewer_requested: boolean;
  // People waiting to be let in. Members see the number; everyone else 0.
  join_request_count: number;
  seeded_by_account_id: string | null;
  last_activity_at: string | null;
  // On the list only: the first few people in it.
  faces?: PeopleRowPerson[];
  // Only present in responses to members; other viewers get null.
  invite_token: string | null;
  korners: KrewKornerSlug[];
  // The order the page's sections run in, as arranged in Settings: space
  // slugs plus `projekts` and `kuddles`. Empty means the default order.
  section_order: string[];
  requirements: ApiKrewRequirementJSON[];
  image_url: string | null;
}

export const apiGetKrews = (
  params: {
    max_id?: string;
    min_id?: string;
    limit?: number;
    scope?: 'mine' | 'discoverable' | 'all';
  } = {},
) => apiRequestGet<ApiKrewJSON[]>('v1/krews', params);

// `inviteToken`: the invite link's key, which lets someone outside an
// invite-only Krew see it before joining.
export const apiGetKrew = (id: string, inviteToken?: string | null) =>
  apiRequestGet<ApiKrewJSON>(
    `v1/krews/${id}`,
    inviteToken ? { k: inviteToken } : undefined,
  );

export const apiGetKrewMembers = (id: string, inviteToken?: string | null) =>
  apiRequestGet<ApiAccountJSON[]>(
    `v1/krews/${id}/members`,
    inviteToken ? { k: inviteToken } : undefined,
  );

// What's happening at the top of the Krew page (members only): the last
// few things done in it, and how much of its chat the viewer hasn't read.
export interface ApiKrewActivityLineJSON {
  kind: 'photos' | 'event' | 'post' | 'joined';
  at: string;
  account: ApiAccountJSON;
  count?: number;
  album?: { id: string; slug?: string; title: string };
  event?: { id: string; slug: string | null; title: string };
  status_id?: string;
}

export interface ApiKrewActivityJSON {
  chat: { conversation_id: string; unread: number };
  lines: ApiKrewActivityLineJSON[];
}

export const apiGetKrewActivity = (id: string) =>
  apiRequestGet<ApiKrewActivityJSON>(`v1/krews/${id}/activity`);

export const apiSetKrewImage = (id: string, image: Blob) => {
  const data = new FormData();
  data.append('image', image);
  return apiRequest<ApiKrewJSON>('PATCH', `v1/krews/${id}`, {
    data: data as unknown as Record<string, unknown>,
  });
};

export interface KrewRequirementInput {
  kind: 'attending_event' | 'located_in' | 'vouched_by_member';
  event_id?: string;
  region?: string;
  vouch_params?: Record<string, unknown>;
}

export const apiCreateKrew = (params: {
  slug: string;
  name: string;
  description?: string;
  access?: KrewAccess;
  discoverable?: boolean;
  governance_framework?: string;
  governance_threshold?: number;
  requirements?: KrewRequirementInput[];
  invite_account_ids?: string[];
}) => apiRequestPost<ApiKrewJSON>('v1/krews', params);

export const apiAttachKorner = (id: string, korner: KrewKornerSlug) =>
  apiRequestPost<ApiKrewJSON>(`v1/krews/${id}/attach`, { korner });

export const apiDetachKorner = (id: string, korner: KrewKornerSlug) =>
  apiRequestDelete<ApiKrewJSON>(`v1/krews/${id}/attach/${korner}`);

export const apiRegenerateInvite = (id: string) =>
  apiRequestPost<ApiKrewJSON>(`v1/krews/${id}/regenerate_invite`, {});

export const apiAddRequirement = (id: string, req: KrewRequirementInput) =>
  apiRequestPost<ApiKrewJSON>(
    `v1/krews/${id}/requirements`,
    req as unknown as Record<string, unknown>,
  );

export const apiRemoveRequirement = (id: string, requirementId: string) =>
  apiRequestDelete<ApiKrewJSON>(`v1/krews/${id}/requirements/${requirementId}`);

export const apiUpdateKrew = (
  id: string,
  params: Partial<{
    name: string;
    description: string;
    access: KrewAccess;
    discoverable: boolean;
    governance_framework: string;
    governance_threshold: number;
    section_order: string[];
  }>,
) => apiRequestPut<ApiKrewJSON>(`v1/krews/${id}`, params);

export const apiArchiveKrew = (id: string) =>
  apiRequestDelete<ApiKrewJSON>(`v1/krews/${id}`);

// Joins, or for an `approval` Krew asks to join (the Krew comes back with
// `viewer_requested`). `inviteToken` is the `k` from an invite link.
export const apiJoinKrew = (id: string, inviteToken?: string | null) =>
  apiRequestPost<ApiKrewJSON>(
    `v1/krews/${id}/join`,
    inviteToken ? { k: inviteToken } : {},
  );

export interface ApiKrewJoinRequestJSON {
  id: string;
  created_at: string;
  account: ApiAccountJSON;
}

export const apiWithdrawKrewJoinRequest = (id: string) =>
  apiRequestDelete<ApiKrewJSON>(`v1/krews/${id}/join_request`);

export const apiGetKrewJoinRequests = (id: string) =>
  apiRequestGet<ApiKrewJoinRequestJSON[]>(`v1/krews/${id}/join_requests`);

export const apiAcceptKrewJoinRequest = (id: string, requestId: string) =>
  apiRequestPost<ApiKrewJSON>(
    `v1/krews/${id}/join_requests/${requestId}/accept`,
    {},
  );

export const apiDeclineKrewJoinRequest = (id: string, requestId: string) =>
  apiRequestPost<ApiKrewJSON>(
    `v1/krews/${id}/join_requests/${requestId}/decline`,
    {},
  );

export const apiInviteToKrew = (id: string, accountIds: string[]) =>
  apiRequestPost<{ invited_account_ids: string[] }>(`v1/krews/${id}/invites`, {
    account_ids: accountIds,
  });

export const apiLeaveKrew = (id: string) =>
  apiRequestPost<ApiKrewJSON>(`v1/krews/${id}/leave`, {});
