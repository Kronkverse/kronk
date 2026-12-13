import api, {
  apiRequestDelete,
  apiRequestGet,
  apiRequestPost,
  apiRequestPut,
} from 'mastodon/api';
import { withAudienceKrews } from 'mastodon/api/krew';
import type { ApiAccountJSON } from 'mastodon/api_types/accounts';
import type { AudiencePeople } from 'mastodon/components/audience_people_panel';
import type { PeopleRowPerson } from 'mastodon/components/people_row';
import type { ReachValue } from 'mastodon/components/reach_dropdown';

// The Library's API (docs/spaces/library.md, Data): books, seen only
// through the reflections the viewer can see, and one reflection per
// person per book.

export interface ApiLibraryPhotoJSON {
  id: string;
  position: number;
  url: string | null;
}

export interface ApiLibraryReflectionJSON {
  id: string;
  book_id: string;
  book_slug: string;
  body: string | null;
  lendable: boolean;
  visibility: ReachValue | null;
  status_id: string | null;
  is_owner: boolean;
  created_at: string;
  updated_at: string;
  account: ApiAccountJSON;
}

export interface ApiLibraryBookJSON {
  id: string;
  // Its page's name in the address (Kronk::NamedLink).
  slug: string;
  title: string;
  author: string;
  reflection_count: number;
  // The first few who reflected, newest first, of those you can see.
  reflectors: PeopleRowPerson[];
  cover_url: string | null;
  created_at: string;
  updated_at: string;
  // On a book's page only.
  reflections?: ApiLibraryReflectionJSON[];
  // On a book's page only: its photos you can see, the cover first.
  photos?: ApiLibraryPhotoJSON[];
}

export type LibraryScope = 'all' | 'mine' | 'mates';

export const apiListLibraryBooks = (scope: LibraryScope) =>
  apiRequestGet<ApiLibraryBookJSON[]>(
    'v1/library/books',
    scope === 'all' ? undefined : { scope },
  );

// The composer's matches as you type (Kronk Search forgives typos).
export const apiSearchLibraryBooks = (q: string) =>
  apiRequestGet<ApiLibraryBookJSON[]>('v1/library/books', { q, limit: 8 });

export const apiGetLibraryBook = (id: string) =>
  apiRequestGet<ApiLibraryBookJSON>(`v1/library/books/${id}`);

interface ReflectionFields {
  body: string;
  lendable: boolean;
}

// A new reflection, on a book picked by id or found or made by its title
// and author. Reach, Krews and people go onto its feed post.
export const apiCreateLibraryReflection = (
  book: { id: string } | { title: string; author: string },
  reflection: ReflectionFields,
  visibility: ReachValue,
  krewIds: string[],
  people: AudiencePeople,
) =>
  apiRequestPost<ApiLibraryReflectionJSON>(
    'v1/library/reflections',
    withAudienceKrews(
      {
        ...('id' in book
          ? { book_id: book.id }
          : { book: { title: book.title, author: book.author } }),
        reflection,
        visibility,
      },
      krewIds,
      people,
    ),
  );

export const apiUpdateLibraryReflection = (
  id: string,
  reflection: ReflectionFields,
) =>
  apiRequestPut<ApiLibraryReflectionJSON>(`v1/library/reflections/${id}`, {
    reflection,
  });

export const apiDeleteLibraryReflection = (id: string) =>
  apiRequestDelete<Record<string, never>>(`v1/library/reflections/${id}`);

// Uploads a photo and puts it on the reflection.
export const apiAddLibraryPhoto = async (reflectionId: string, file: File) => {
  const form = new FormData();
  form.append('file', file);
  const media = await api().post<{ id: string }>('/api/v2/media', form);
  return apiRequestPost<ApiLibraryPhotoJSON>(
    `v1/library/reflections/${reflectionId}/photos`,
    { photo: { media_id: media.data.id } },
  );
};

export const apiDeleteLibraryPhoto = (id: string) =>
  apiRequestDelete<Record<string, never>>(`v1/library/photos/${id}`);
