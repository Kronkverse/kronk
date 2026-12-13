import {
  apiRequestDelete,
  apiRequestGet,
  apiRequestPatch,
  apiRequestPost,
} from 'mastodon/api';

// KornerAttachment REST surface — the cross-korner join primitive
// (docs/korners/adding_a_korner.md (Korner attachments) §3.1). Phase 2: the thin client
// wrapper. The hook (`useAttachments`) is the consumer; components
// should not talk to axios directly.

export type AttachmentKind = 'spawn' | 'link' | 'reference';

// Who can see a record (Korner attachments §2.7; decisions.md, 2026-10-25
// "Konnections carry audience: Same as"): a reach tier plus the Krews it is
// for. Krews the viewer may not see named are only counted
// (`hidden_krews`). `followable`: another record could take this audience.
export interface AttachmentAudience {
  tier: 'public' | 'mates' | 'orbit' | 'self_only' | null;
  krews: { id: string; name: string; slug: string }[];
  hidden_krews: number;
  followable: boolean;
}

// What a Konnected record's card draws (Kronk::KonnectedPreview); each
// korner fills its own fields. Null for a korner that stays a tile.
export interface KonnectedPreviewJSON {
  // Map: the Place's spot.
  latitude?: number;
  longitude?: number;
  address?: string | null;
  // Albutts: up to four photos, and how many there are.
  photos?: string[];
  photo_count?: number;
  // Kalendar.
  start_time?: string | null;
  end_time?: string | null;
  location?: string | null;
  // Booth, Cinema, Karporn, Wachuneed, an event: its picture.
  image?: string | null;
  // Booth's artist, a kronikle's opening lines.
  line?: string | null;
}

export interface AttachmentEndpointPreview {
  slug: string;
  id: string | null;
  title: string | null;
  // What it is beside its title ("event", "Krew"; a gang says gang).
  noun?: string | null;
  url: string | null;
  missing?: boolean;
  // Null for a korner without an audience (a Krew, a proposal).
  audience?: AttachmentAudience | null;
  preview?: KonnectedPreviewJSON | null;
}

// The end of a Konnection that leads, when the other follows its audience.
export type AudienceFollowsEnd = 'source' | 'target';

export interface ApiAttachmentJSON {
  id: string;
  source_slug: string;
  source_id: string;
  target_slug: string;
  target_id: string;
  kind: AttachmentKind;
  metadata: Record<string, unknown> | null;
  created_at: string;
  // 'target': the source follows the target's audience.
  audience_follows?: AudienceFollowsEnd | null;
  // The viewer made it, so may take it off without looking after either
  // end (anyone in a projekt, for what they Konnected to it).
  mine?: boolean;
  source: AttachmentEndpointPreview;
  target: AttachmentEndpointPreview;
}

// Extends `Record<string, unknown>` so it's structurally assignable to
// the shape `apiRequestPost` expects — a bare named interface would
// require an explicit index signature, and `type` aliases trip the
// project's `consistent-type-definitions` lint rule.
export interface CreateAttachmentInput extends Record<string, unknown> {
  source_slug: string;
  source_id: string;
  target_slug: string;
  target_id: string;
  // POST refuses `spawn` — framework-only. Client can create link or
  // reference attachments; spawn rows land via the factory on server
  // side (Phase 3 wiring).
  kind: Exclude<AttachmentKind, 'spawn'>;
  metadata?: Record<string, unknown>;
}

export const apiGetAttachmentsBySource = (slug: string, id: string) =>
  apiRequestGet<ApiAttachmentJSON[]>('v1/attachments', {
    source: `${slug}/${id}`,
  });

export const apiGetAttachmentsByTarget = (slug: string, id: string) =>
  apiRequestGet<ApiAttachmentJSON[]>('v1/attachments', {
    target: `${slug}/${id}`,
  });

export const apiCreateAttachment = (input: CreateAttachmentInput) =>
  apiRequestPost<ApiAttachmentJSON>('v1/attachments', input);

// Set or clear Same as on a link: the end that leads, or null to stop.
export const apiUpdateAttachmentAudience = (
  id: string,
  audienceFollows: AudienceFollowsEnd | null,
) =>
  apiRequestPatch<ApiAttachmentJSON>(`v1/attachments/${id}`, {
    audience_follows: audienceFollows,
  });

// A composer's look at a record it could follow, before its own exists:
// that record's audience and title, and whether a new record in
// `forKorner`, made by the viewer, can follow it (`followable`, else
// `reason`).
export interface AttachmentAudienceLookup extends AttachmentAudience {
  title: string | null;
  reason: string | null;
}

export const apiGetAttachmentAudience = (
  korner: string,
  id: string,
  forKorner: string,
) =>
  apiRequestGet<AttachmentAudienceLookup>('v1/attachments/audience', {
    korner,
    id,
    for: forKorner,
  });

export const apiDeleteAttachment = (id: string) =>
  apiRequestDelete(`v1/attachments/${id}`);

// Candidate rows for `<AttachmentPicker>` — the shape mirrors
// `AttachmentEndpointPreview` (spec §3.1) but is always populated
// (no `missing` variant). The server ILIKEs `q` against title/name/
// display_name on the target korner's primary AR class and scopes to
// what the current account can see.
export interface AttachmentCandidateJSON {
  slug: string;
  id: string;
  title: string | null;
  // What it is beside its title ("event", "Krew").
  noun?: string | null;
  url: string;
  // Kalendar events only: when it starts (ISO 8601).
  starts_at?: string;
  // A second line, where the korner has one (a Place's address).
  subtitle?: string | null;
}

export const apiSearchAttachmentCandidates = (
  targetKorner: string,
  query: string,
  limit = 20,
  past = false,
  // One record by id (a composer's `?konnect=` tile wants its title).
  id?: string,
) =>
  apiRequestGet<AttachmentCandidateJSON[]>('v1/attachments/candidates', {
    korner: targetKorner,
    q: query,
    limit,
    ...(past ? { past: 1 } : {}),
    ...(id ? { id } : {}),
  });
