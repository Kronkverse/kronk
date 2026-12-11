import api, {
  apiRequestDelete,
  apiRequestGet,
  apiRequestPost,
} from 'mastodon/api';
import type { ApiAccountJSON } from 'mastodon/api_types/accounts';
import type {
  ApiNudgeConversationJSON,
  ApiNudgeConversationDetail,
  ApiNudgeMessageJSON,
} from 'mastodon/api_types/nudges_conversations';

export const apiListNudgeConversations = () =>
  apiRequestGet<ApiNudgeConversationJSON[]>('v1/nudges/conversations');

// Your Mates, by username. With `q`, those whose username or display name
// contains it: the list is one page long, so a search has to ask the server.
export const apiListNudgeMates = (q?: string) =>
  apiRequestGet<ApiAccountJSON[]>(
    'v1/nudges/mates',
    q ? { q, limit: 200 } : { limit: 200 },
  );

// `listingId`: the Wachuneed listing the chat is about, from "Message the
// poster". A poster who is not your Mate can still be written to when that
// listing's "who can message you" takes you in (docs/spaces/wachuneed.md,
// Enquiries). `libraryReflectionId`: likewise, Ask to borrow on a Library
// reflection whose writer can lend their copy (docs/spaces/library.md).
export const apiOpenMateConversation = (
  accountId: string,
  listingId?: string,
  libraryReflectionId?: string,
) =>
  apiRequestPost<ApiNudgeConversationJSON>('v1/nudges/conversations', {
    account_id: accountId,
    ...(listingId ? { listing_id: listingId } : {}),
    ...(libraryReflectionId
      ? { library_reflection_id: libraryReflectionId }
      : {}),
  });

export const apiGetNudgeConversation = (id: string) =>
  apiRequestGet<ApiNudgeConversationDetail>(`v1/nudges/conversations/${id}`);

// Who's in a chat, in the order they joined, for its Members list.
export const apiGetNudgeConversationMembers = (id: string) =>
  apiRequestGet<ApiAccountJSON[]>(`v1/nudges/conversations/${id}/members`);

// Paginated "load older" — returns just `{ stream }`, without the
// conversation envelope, since it's an incremental page.
export const apiGetNudgeConversationPage = (id: string, before: string) =>
  apiRequestGet<{ stream: ApiNudgeConversationDetail['stream'] }>(
    `v1/nudges/conversations/${id}`,
    { before },
  );

// `listingId` rides along on a chat opened from a Wachuneed listing: the
// first message to a poster who is not your Mate carries it, as
// `libraryReflectionId` does from Ask to borrow.
export const apiSendNudgeMessage = (
  conversationId: string,
  body: string,
  mediaAttachmentIds: string[] = [],
  listingId?: string,
  libraryReflectionId?: string,
) =>
  apiRequestPost<ApiNudgeMessageJSON>(
    `v1/nudges/conversations/${conversationId}/messages`,
    {
      body,
      media_attachment_ids: mediaAttachmentIds,
      ...(listingId ? { listing_id: listingId } : {}),
      ...(libraryReflectionId
        ? { library_reflection_id: libraryReflectionId }
        : {}),
    },
  );

export const apiDeleteNudgeMessage = (
  conversationId: string,
  messageId: string,
) =>
  apiRequestDelete<ApiNudgeMessageJSON>(
    `v1/nudges/conversations/${conversationId}/messages/${messageId}`,
  );

export const apiAcceptNudgeInvite = (conversationId: string) =>
  apiRequestPost<ApiNudgeConversationJSON>(
    `v1/nudges/conversations/${conversationId}/accept_invite`,
  );

export const apiDeclineNudgeInvite = (conversationId: string) =>
  apiRequestPost<Record<string, never>>(
    `v1/nudges/conversations/${conversationId}/decline_invite`,
  );

export const apiLeaveNudgeConversation = (conversationId: string) =>
  apiRequestPost<Record<string, never>>(
    `v1/nudges/conversations/${conversationId}/leave`,
  );

export const apiMuteNudgeConversation = (conversationId: string) =>
  apiRequestPost<ApiNudgeConversationJSON>(
    `v1/nudges/conversations/${conversationId}/mute`,
  );

export const apiUnmuteNudgeConversation = (conversationId: string) =>
  apiRequestPost<ApiNudgeConversationJSON>(
    `v1/nudges/conversations/${conversationId}/unmute`,
  );

// Upload a file to Mastodon's media endpoint. Returns the id we can
// then attach to a Nudge message. Uses the axios instance directly
// because FormData needs a multipart POST.
interface ApiUploadedMedia {
  id: string;
  type: string;
  url: string | null;
  preview_url: string | null;
}

export const apiUploadMedia = async (file: File): Promise<ApiUploadedMedia> => {
  const form = new FormData();
  form.append('file', file);
  const response = await api().post<ApiUploadedMedia>('/api/v2/media', form);
  return response.data;
};

export const apiMarkNudgeConversationRead = (
  conversationId: string,
  upToMessageId?: string,
) =>
  apiRequestPost<ApiNudgeConversationJSON>(
    `v1/nudges/conversations/${conversationId}/read`,
    upToMessageId ? { up_to_message_id: upToMessageId } : {},
  );

export const apiAddNudgeReaction = (
  conversationId: string,
  messageId: string,
  symbol: string,
) =>
  apiRequestPost<ApiNudgeMessageJSON>(
    `v1/nudges/conversations/${conversationId}/messages/${messageId}/reactions`,
    { symbol },
  );

export const apiRemoveNudgeReaction = (
  conversationId: string,
  messageId: string,
  symbol: string,
) =>
  apiRequestDelete<ApiNudgeMessageJSON>(
    `v1/nudges/conversations/${conversationId}/messages/${messageId}/reactions/${encodeURIComponent(symbol)}`,
  );
