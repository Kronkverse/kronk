import {
  apiRequestDelete,
  apiRequestGet,
  apiRequestPatch,
  apiRequestPost,
} from 'mastodon/api';
import type { ApiMapCountryJSON } from 'mastodon/api/map';

// Map Places — exact spots with an address, Map's linkable record: a
// location is a Konnection to a Place (docs/spaces/map.md, Places).
// Mirrors app/controllers/api/v1/map/places_controller.rb. Its Kustodians
// (its maker first) edit and delete it (decisions.md, 2026-12-22).

export interface ApiMapPlaceJSON {
  id: string;
  name: string;
  address: string | null;
  latitude: number;
  longitude: number;
  country?: ApiMapCountryJSON | null;
  url: string; // the Place's page, /hub/map/places/<id>
  maker: { id: string; acct: string; display_name: string } | null;
  // You look after it: one of its Kustodians.
  is_owner: boolean;
  // You've been asked to look after it and haven't said yet.
  kustodian_invited?: boolean;
  created_at: string;
}

// Someone who looks after a Place, or has been asked to.
export interface ApiMapKustodianJSON {
  account: {
    id: string;
    username: string;
    acct: string;
    display_name: string;
    avatar: string;
  };
  accepted: boolean;
  invited_by: string | null;
}

export interface MapPlacesQuery extends Record<string, unknown> {
  // `<west>,<south>,<east>,<north>`
  bbox?: string;
  // `<lat>,<lng>`, with `radius_km` (default 5)
  near?: string;
  radius_km?: number;
  // name or address
  q?: string;
  limit?: number;
}

export interface MapPlaceInput extends Record<string, unknown> {
  name: string;
  address?: string | null;
  // Leave both out to have the server find the address.
  latitude?: number;
  longitude?: number;
}

export const apiGetMapPlaces = (query: MapPlacesQuery = {}) =>
  apiRequestGet<ApiMapPlaceJSON[]>('v1/map/places', query);

export const apiGetMapPlace = (id: string) =>
  apiRequestGet<ApiMapPlaceJSON>(`v1/map/places/${id}`);

export const apiCreateMapPlace = (input: MapPlaceInput) =>
  apiRequestPost<ApiMapPlaceJSON>('v1/map/places', input);

export const apiUpdateMapPlace = (id: string, input: Partial<MapPlaceInput>) =>
  apiRequestPatch<ApiMapPlaceJSON>(`v1/map/places/${id}`, input);

export const apiDeleteMapPlace = (id: string) =>
  apiRequestDelete(`v1/map/places/${id}`);

// Kustodians (app/controllers/api/v1/map/places/kustodians_controller.rb).
export const apiGetMapKustodians = (placeId: string) =>
  apiRequestGet<ApiMapKustodianJSON[]>(`v1/map/places/${placeId}/kustodians`);

export const apiInviteMapKustodian = (placeId: string, accountId: string) =>
  apiRequestPost<ApiMapKustodianJSON>(`v1/map/places/${placeId}/kustodians`, {
    account_id: accountId,
  });

export const apiAcceptMapKustodian = (placeId: string) =>
  apiRequestPost<ApiMapKustodianJSON>(
    `v1/map/places/${placeId}/kustodians/accept`,
  );

// Step down, turn an invite down, or take back an invite.
export const apiRemoveMapKustodian = (placeId: string, accountId: string) =>
  apiRequestDelete(`v1/map/places/${placeId}/kustodians/${accountId}`);
