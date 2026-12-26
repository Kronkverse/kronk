import { useCallback, useEffect, useState } from 'react';

import type {
  ApiAttachmentJSON,
  AttachmentKind,
} from 'mastodon/api/attachments';
import {
  apiCreateAttachment,
  apiDeleteAttachment,
  apiGetAttachmentsBySource,
  apiGetAttachmentsByTarget,
} from 'mastodon/api/attachments';

// useAttachments — the client half of the KornerAttachment primitive
// (docs/korners/adding_a_korner.md (Korner attachments) §4.1). Reads a record's
// attachments both ways (`attached`: what it links to; `attachedFrom`:
// what links to it) and exposes add / remove helpers. `<AttachmentSection>`
// is the primary consumer; adopt this hook directly if the surface
// needs custom rendering (rare — prefer the shared component).
//
// Phase 2: read + write link/reference; spawn attachments are
// framework-only (created by a server-side factory) so the hook
// doesn't expose an `addSpawn`. No korner spawns today; if one does,
// call `refresh()` after the record save to pull the new row in.
//
// Best-effort error handling matches `useAvailableKrews`: on failure
// the list is empty and the surface stays usable. Real errors surface
// via the `error` return so callers can render a state banner if they
// want to.

// One record's Konnected list can be on a page twice: the squares under
// its title and the cards lower down (`<AttachmentSection squares>` and
// `cardsOnly`, 2026-12-15). Each holds its own copy, so a change made from
// one is announced, and every copy of that record's list reads it again.
// Otherwise a Konnected Place's map, or a Same as change, only showed after
// a reload.
const CHANGED = 'kronk:attachments-changed';

interface ChangedDetail {
  slug: string;
  id: string;
}

const announceChange = (slug: string, id: string) => {
  window.dispatchEvent(
    new CustomEvent<ChangedDetail>(CHANGED, { detail: { slug, id } }),
  );
};

interface UseAttachmentsResult {
  attached: ApiAttachmentJSON[];
  attachedFrom: ApiAttachmentJSON[];
  loading: boolean;
  error: unknown;
  addLink: (
    targetSlug: string,
    targetId: string,
    kind?: Exclude<AttachmentKind, 'spawn'>,
    metadata?: Record<string, unknown>,
  ) => Promise<ApiAttachmentJSON | null>;
  removeLink: (attachmentId: string) => Promise<void>;
  refresh: () => void;
}

export const useAttachments = (
  sourceSlug: string,
  sourceId: string | number | null | undefined,
): UseAttachmentsResult => {
  const [attached, setAttached] = useState<ApiAttachmentJSON[]>([]);
  const [attachedFrom, setAttachedFrom] = useState<ApiAttachmentJSON[]>([]);
  const [loading, setLoading] = useState<boolean>(false);
  const [error, setError] = useState<unknown>(null);
  const [tick, setTick] = useState(0);

  const idStr = sourceId == null ? null : String(sourceId);

  useEffect(() => {
    if (!idStr) {
      setAttached([]);
      setAttachedFrom([]);
      return undefined;
    }

    let cancelled = false;
    setLoading(true);
    setError(null);

    void (async () => {
      try {
        const [from, to] = await Promise.all([
          apiGetAttachmentsBySource(sourceSlug, idStr),
          apiGetAttachmentsByTarget(sourceSlug, idStr),
        ]);
        // eslint-disable-next-line @typescript-eslint/no-unnecessary-condition -- `cancelled` mutates in cleanup after the await; TS can't see it across the closure.
        if (cancelled) return;
        setAttached(from);
        setAttachedFrom(to);
      } catch (e) {
        // eslint-disable-next-line @typescript-eslint/no-unnecessary-condition -- see comment above.
        if (cancelled) return;
        setError(e);
        setAttached([]);
        setAttachedFrom([]);
      } finally {
        // eslint-disable-next-line @typescript-eslint/no-unnecessary-condition -- see comment above.
        if (!cancelled) setLoading(false);
      }
    })();

    return () => {
      cancelled = true;
    };
  }, [sourceSlug, idStr, tick]);

  // Read again when another copy of this record's list changes it.
  useEffect(() => {
    if (!idStr) return undefined;
    const onChanged = (e: Event) => {
      const { slug, id } = (e as CustomEvent<ChangedDetail>).detail;
      if (slug === sourceSlug && id === idStr) setTick((t) => t + 1);
    };
    window.addEventListener(CHANGED, onChanged);
    return () => {
      window.removeEventListener(CHANGED, onChanged);
    };
  }, [sourceSlug, idStr]);

  // Every copy reads again, this one included (it hears its own news).
  const refresh = useCallback(() => {
    if (idStr) announceChange(sourceSlug, idStr);
    else setTick((t) => t + 1);
  }, [sourceSlug, idStr]);

  const addLink = useCallback(
    async (
      targetSlug: string,
      targetId: string,
      kind: Exclude<AttachmentKind, 'spawn'> = 'link',
      metadata?: Record<string, unknown>,
    ) => {
      if (!idStr) return null;

      const created = await apiCreateAttachment({
        source_slug: sourceSlug,
        source_id: idStr,
        target_slug: targetSlug,
        target_id: targetId,
        kind,
        metadata,
      });
      setAttached((prev) => [created, ...prev]);
      announceChange(sourceSlug, idStr);
      return created;
    },
    [sourceSlug, idStr],
  );

  const removeLink = useCallback(
    async (attachmentId: string) => {
      await apiDeleteAttachment(attachmentId);
      setAttached((prev) => prev.filter((a) => a.id !== attachmentId));
      setAttachedFrom((prev) => prev.filter((a) => a.id !== attachmentId));
      if (idStr) announceChange(sourceSlug, idStr);
    },
    [sourceSlug, idStr],
  );

  return {
    attached,
    attachedFrom,
    loading,
    error,
    addLink,
    removeLink,
    refresh,
  };
};
