import api, {
  apiRequestDelete,
  apiRequestGet,
  apiRequestPost,
  apiRequestPut,
} from 'mastodon/api';
import type {
  FtdAccount,
  FtdCategory,
  FtdComment,
  FtdCover,
  FtdItem,
  FtdItemKind,
  FtdItemRow,
  FtdMyceliumItem,
  FtdProject,
  FtdProjectSummary,
  FtdTask,
  FtdUpdate,
} from 'mastodon/api_types/freethedream';

// FreeTheDream's mechanism. Backend: Api::V1::Freethedream::*
// (docs/spaces/freethedream.md, "The mechanism").

const base = 'v1/freethedream';

export interface FtdProjectParams {
  title?: string;
  description?: string;
  ends_on?: string | null;
  cover_media_attachment_id?: string | null;
  krew_id?: string;
  done?: boolean;
  parent_id?: string;
  section_order?: string[];
  chat?: boolean;
  // Its threshold (a projekt's own): null takes a measure off.
  threshold_people?: number | null;
  threshold_things?: number | null;
}

// A projekt page's sections in their usual order: its spaces, then its
// Activity (Freethedream::Project::SECTION_KEYS).
export const FTD_SPACES = [
  'kalendar',
  'schedule',
  'albutts',
  'kronikles',
  'kuestions',
] as const;
// Its chat is turned on in Edit rather than from Konnect, so it is a
// section but not one of FTD_SPACES.
export const FTD_SECTION_KEYS = [...FTD_SPACES, 'nudges', 'updates'] as const;
export const FTD_SECTION_ORDER = FTD_SECTION_KEYS;

export interface FtdItemParams {
  project_id?: string;
  need_id?: string;
  kind?: FtdItemKind;
  task?: FtdTask;
  // A Decide's choices; none for Yes or No.
  options?: string[];
  title?: string;
  body?: string;
  category?: FtdCategory | null;
  quantity?: number;
  unit?: string;
  more_welcome?: boolean;
}

export interface FtdMyceliumParams {
  category?: FtdCategory;
  title?: string;
  note?: string;
  quantity?: number;
}

export const apiFtdProjects = (scope: 'all' | 'mine', krewId?: string) =>
  apiRequestGet<FtdProjectSummary[]>(`${base}/projects`, {
    scope,
    krew_id: krewId,
  });

export const apiFtdProject = (id: string) =>
  apiRequestGet<FtdProject>(`${base}/projects/${id}`);

// You've looked at this project's or section's talk.
export const apiFtdSeen = (id: string) =>
  apiRequestPost(`${base}/projects/${id}/seen`);

// A new project or section can start with the sections inside it and the
// gear all of it needs.
export interface FtdStarter {
  sections?: string[];
  needs?: {
    title: string;
    quantity: number;
    unit: string;
    more_welcome: boolean;
    category?: FtdCategory;
  }[];
}

export const apiFtdCreateProject = (
  project: FtdProjectParams,
  starter: FtdStarter = {},
) => apiRequestPost<FtdProject>(`${base}/projects`, { project, ...starter });

export const apiFtdUpdateProject = (id: string, project: FtdProjectParams) =>
  apiRequestPut<FtdProject>(`${base}/projects/${id}`, { project });

export const apiFtdRemoveProject = (id: string) =>
  apiRequestDelete(`${base}/projects/${id}`);

export type FtdProjectAction =
  | 'join'
  | 'leave'
  | 'join_gang'
  | 'leave_gang'
  | 'take_over';

export const apiFtdProjectAction = (id: string, action: FtdProjectAction) =>
  apiRequestPost<FtdProject>(`${base}/projects/${id}/${action}`);

// Ask people in the projekt into a Komponent; each gets a Nudge.
export const apiFtdInviteGang = (id: string, accountIds: string[]) =>
  apiRequestPost<{ invited: string[] }>(`${base}/projects/${id}/invite_gang`, {
    account_ids: accountIds,
  });

// Assign a fractal to someone in the projekt, or take them off it.
export const apiFtdAssign = (
  id: string,
  accountId: string,
  assigned: boolean,
) =>
  apiRequestPost(`${base}/projects/${id}/${assigned ? 'assign' : 'unassign'}`, {
    account_id: accountId,
  });

// Its chat, for its page: the Nudges conversation and what's unread.
export const apiFtdChat = (id: string) =>
  apiRequestGet<{ conversation_id: string; unread: number }>(
    `${base}/projects/${id}/chat`,
  );

// Konnect → a space: turns it on, so it gets its section.
export const apiFtdTurnOnSpace = (id: string, korner: string) =>
  apiRequestPost<FtdProject>(`${base}/projects/${id}/spaces`, { korner });

// A cover photo goes up as ordinary media first; the project then points
// at it (cover_media_attachment_id).
export const apiFtdUploadCover = async (file: File) => {
  const form = new FormData();
  form.append('file', file);
  const response = await api().post<FtdCover>('/api/v2/media', form);
  return response.data;
};

export const apiFtdRsvp = (
  eventId: string,
  status: 'going' | 'interested' | 'remove',
) => apiRequestPost(`v1/events/${eventId}/rsvp`, { status });

// Fold a Komponent into another of its projekt's; returns the other one.
export const apiFtdMergeProject = (id: string, into: string) =>
  apiRequestPost<FtdProject>(`${base}/projects/${id}/merge`, { into });

export const apiFtdHandOverProject = (id: string, accountId: string) =>
  apiRequestPost<FtdProject>(`${base}/projects/${id}/hand_over`, {
    account_id: accountId,
  });

export const apiFtdAnswerRequest = (
  projectId: string,
  accountId: string,
  answer: 'accept' | 'decline',
) =>
  apiRequestPost<FtdProject>(
    `${base}/projects/${projectId}/requests/${accountId}/${answer}`,
  );

export const apiFtdAddDependency = (projectId: string, dependsOnId: string) =>
  apiRequestPost<FtdProject>(`${base}/projects/${projectId}/dependencies`, {
    depends_on_id: dependsOnId,
  });

export const apiFtdRemoveDependency = (
  projectId: string,
  dependsOnId: string,
) =>
  apiRequestDelete<FtdProject>(
    `${base}/projects/${projectId}/dependencies/${dependsOnId}`,
  );

export const apiFtdActivity = (projectId: string) =>
  apiRequestGet<FtdUpdate[]>(`${base}/projects/${projectId}/activity`);

export const apiFtdItem = (id: string) =>
  apiRequestGet<FtdItem>(`${base}/items/${id}`);

export const apiFtdCreateItem = (item: FtdItemParams) =>
  apiRequestPost<FtdItem>(`${base}/items`, { item });

export const apiFtdUpdateItem = (id: string, item: FtdItemParams) =>
  apiRequestPut<FtdItem>(`${base}/items/${id}`, { item });

export const apiFtdRemoveItem = (id: string) =>
  apiRequestDelete(`${base}/items/${id}`);

export type FtdItemAction =
  | 'claim'
  | 'unclaim'
  | 'take_over'
  | 'done'
  | 'undone';

export const apiFtdItemAction = (id: string, action: FtdItemAction) =>
  apiRequestPost<FtdItem>(`${base}/items/${id}/${action}`);

// Move a checklist entry from one part of the projekt to another (into a
// fractal, out of one, or between them).
export const apiFtdMoveItem = (id: string, fromId: string, toId: string) =>
  apiRequestPost<FtdItem>(`${base}/items/${id}/move`, {
    from_project_id: fromId,
    to_project_id: toId,
  });

// Suggest someone in the projekt for a checklist entry, or take the
// suggestion back (Kommons "Tagging people on a checklist item"); with no
// one given, it's you saying it's not for you.
export const apiFtdSuggest = (
  id: string,
  accountId: string | null,
  on: boolean,
) =>
  apiRequestPost<FtdItem>(
    `${base}/items/${id}/${on ? 'suggest' : 'unsuggest'}`,
    accountId ? { account_id: accountId } : {},
  );

// How much of a need you're bringing (0 takes it back); from your
// Mycelium when `myceliumItemId` is given.
export const apiFtdBring = (
  id: string,
  quantity: number,
  myceliumItemId?: string,
) =>
  apiRequestPost<FtdItem>(`${base}/items/${id}/bring`, {
    quantity,
    mycelium_item_id: myceliumItemId,
  });

export const apiFtdHandOverItem = (id: string, accountId: string) =>
  apiRequestPost<FtdItem>(`${base}/items/${id}/hand_over`, {
    account_id: accountId,
  });

export const apiFtdPlace = (itemId: string, projectId: string) =>
  apiRequestPost<FtdItem>(`${base}/items/${itemId}/placements`, {
    project_id: projectId,
  });

export const apiFtdUnplace = (itemId: string, projectId: string) =>
  apiRequestDelete<FtdItem>(`${base}/items/${itemId}/placements/${projectId}`);

export const apiFtdComment = (
  subjectType: 'project' | 'item',
  subjectId: string,
  body: string,
  parentId?: string,
  quotedItemId?: string,
) =>
  apiRequestPost<FtdComment[]>(`${base}/comments`, {
    subject_type: subjectType,
    subject_id: subjectId,
    body,
    parent_id: parentId,
    quoted_item_id: quotedItemId,
  });

// People in the emergence to tag in talk, matching what's after the @.
export const apiFtdMentionable = (projectId: string, q: string) =>
  apiRequestGet<FtdAccount[]>(`${base}/comments/mentionable`, {
    project_id: projectId,
    q,
  });

export const apiFtdRemoveComment = (id: string) =>
  apiRequestDelete<FtdComment[]>(`${base}/comments/${id}`);

export const apiFtdResolveThread = (id: string, resolved: boolean) =>
  apiRequestPost<FtdComment[]>(
    `${base}/comments/${id}/${resolved ? 'resolve' : 'unresolve'}`,
  );

// Mycelium: what you have, private to you; offering it into an emergence
// is sharing it there.
export const apiFtdMycelium = (forItem?: string) =>
  apiRequestGet<FtdMyceliumItem[]>(
    `${base}/mycelium`,
    forItem ? { for_item: forItem } : undefined,
  );

export const apiFtdCreateMycelium = (mycelium_item: FtdMyceliumParams) =>
  apiRequestPost<FtdMyceliumItem>(`${base}/mycelium`, { mycelium_item });

export const apiFtdUpdateMycelium = (
  id: string,
  mycelium_item: FtdMyceliumParams,
) =>
  apiRequestPut<FtdMyceliumItem>(`${base}/mycelium/${id}`, { mycelium_item });

export const apiFtdRemoveMycelium = (id: string) =>
  apiRequestDelete(`${base}/mycelium/${id}`);

export const apiFtdOfferMycelium = (
  id: string,
  projectId: string,
  quantity?: number,
) =>
  apiRequestPost<FtdMyceliumItem>(`${base}/mycelium/${id}/offer`, {
    project_id: projectId,
    quantity,
  });

export const apiFtdWithdrawMycelium = (id: string, projectId: string) =>
  apiRequestPost<FtdMyceliumItem>(`${base}/mycelium/${id}/withdraw`, {
    project_id: projectId,
  });

export const apiFtdMyceliumSuggestions = (id: string, projectId: string) =>
  apiRequestGet<FtdItemRow[]>(`${base}/mycelium/${id}/suggestions`, {
    project_id: projectId,
  });
