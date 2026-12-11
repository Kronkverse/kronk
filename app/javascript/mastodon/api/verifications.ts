import { apiRequestDelete, apiRequestGet, apiRequestPost } from 'mastodon/api';
import type { ApiAccountJSON } from 'mastodon/api_types/accounts';

// Verification (docs/spaces/profile.md, Verification): a Mate's Verify on
// Kronk (purple tick) and an Anthemos bump (glaucous tick, which replaces
// the purple).

export type VerificationLayer = 'kronk' | 'anthemos';

interface LayerJSON {
  count: number;
  verifiers: ApiAccountJSON[];
}

export interface ApiVerificationJSON {
  tick: VerificationLayer | null;
  kronk: LayerJSON;
  anthemos: LayerJSON;
  verified_by_you: Record<VerificationLayer, boolean>;
  can_verify: boolean;
}

export const apiGetVerification = (accountId: string) =>
  apiRequestGet<ApiVerificationJSON>(`v1/accounts/${accountId}/verifications`);

// A Mate's Verify, on the Kronk layer.
export const apiVerify = (accountId: string) =>
  apiRequestPost('v1/verifications', { account_id: accountId });

export const apiWithdrawVerification = (
  accountId: string,
  layer: VerificationLayer,
) => apiRequestDelete(`v1/verifications/${accountId}`, { layer });
