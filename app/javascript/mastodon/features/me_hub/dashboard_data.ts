import { apiRequestGet } from 'mastodon/api';
import { apiGetLiveLocations } from 'mastodon/api/map_live';
import type { ApiLiveLocationJSON } from 'mastodon/api/map_live';
import { apiListNudgeConversations } from 'mastodon/api/nudges_conversations';
import { apiGetNudgeUnseenCount } from 'mastodon/api/nudges_notifications';
import { apiGetRoses, apiGetSentRoses } from 'mastodon/api/rose';
import type { ApiAccountJSON } from 'mastodon/api_types/accounts';
import type { ApiNudgeConversationJSON } from 'mastodon/api_types/nudges_conversations';

// What the Me dashboard's three boxes show (docs/spaces/profile.md, Me:
// the dashboard), each from an API the app already has. Nothing here is
// new on the server. A source that fails leaves its rows out rather than
// the whole box.

const settle = async <T>(p: Promise<T>, fallback: T): Promise<T> => {
  try {
    return await p;
  } catch {
    return fallback;
  }
};

// Left: Notifications, then your latest chats.
export interface NudgesSnapshot {
  unseen: number;
  chats: ApiNudgeConversationJSON[];
}

export const loadNudges = async (): Promise<NudgesSnapshot> => {
  const [count, chats] = await Promise.all([
    settle(apiGetNudgeUnseenCount(), { unseen_count: 0 }),
    settle(apiListNudgeConversations(), []),
  ]);
  return {
    unseen: count.unseen_count,
    chats: chats.filter((c) => !c.request && c.preview).slice(0, 4),
  };
};

// Right: around you now. No "who's online": Kronk has no presence signal,
// by design (docs/spaces/nudges.md).
interface MomentJSON {
  id: string;
  caption: string | null;
  account: ApiAccountJSON;
}

interface RoomJSON {
  id: string;
  name: string;
  occupancy: number;
}

export interface AroundSnapshot {
  moments: MomentJSON[];
  huddle: number;
  rooms: RoomJSON[];
  live: ApiLiveLocationJSON[];
}

export const loadAround = async (myId: string): Promise<AroundSnapshot> => {
  const [moments, count, rooms, live] = await Promise.all([
    settle(apiRequestGet<MomentJSON[]>('v1/moments', { filter: 'active' }), []),
    settle(apiRequestGet<{ participants: number }>('v1/huddle/count'), {
      participants: 0,
    }),
    settle(apiRequestGet<RoomJSON[]>('v1/huddle/rooms'), []),
    settle(apiGetLiveLocations(), []),
  ]);
  return {
    moments: moments.filter((m) => m.account.id !== myId).slice(0, 3),
    huddle: count.participants,
    rooms: rooms.filter((r) => r.occupancy > 0).slice(0, 3),
    live: live.slice(0, 3),
  };
};

// Bottom: coming up, and what's waiting on you.
interface EventJSON {
  id: string;
  title: string;
  start_time: string;
  rsvp: string | null;
}

export interface ComingUpSnapshot {
  events: EventJSON[];
  requests: ApiAccountJSON[];
  rosesBack: ApiAccountJSON[];
}

export const loadComingUp = async (): Promise<ComingUpSnapshot> => {
  const [events, requests, received, sent] = await Promise.all([
    settle(apiRequestGet<EventJSON[]>('v1/events', { filter: 'upcoming' }), []),
    settle(apiRequestGet<ApiAccountJSON[]>('v1/mate_requests'), []),
    settle(apiGetRoses(), []),
    settle(apiGetSentRoses(), []),
  ]);
  // A rose to send back: one you got today from someone you haven't sent
  // one to today.
  const sentTo = new Set(sent.map((r) => r.to_account.id));
  const rosesBack = received
    .map((r) => r.from_account)
    .filter((a) => !sentTo.has(a.id))
    .filter((a, i, all) => all.findIndex((b) => b.id === a.id) === i);
  return {
    events: events.filter((e) => e.rsvp === 'going').slice(0, 3),
    requests,
    rosesBack,
  };
};
