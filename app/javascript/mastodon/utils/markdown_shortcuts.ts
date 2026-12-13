// Ctrl+B / Ctrl+I (Cmd on a Mac) in a post or Kronikle composer: wrap the
// selection in ** (bold) or * (italic), or take the markers off again if it
// already has them. The server reads them in Kronk::PostMarkdown, Kronikles
// in render_markdown.tsx.

export type MarkdownMarker = '**' | '*';

export interface MarkdownEdit {
  text: string;
  selectionStart: number;
  selectionEnd: number;
}

interface ShortcutKey {
  key: string;
  ctrlKey: boolean;
  metaKey: boolean;
  altKey: boolean;
  shiftKey: boolean;
}

export const markerForKey = (e: ShortcutKey): MarkdownMarker | null => {
  if (!(e.ctrlKey || e.metaKey) || e.altKey || e.shiftKey) return null;

  const key = e.key.toLowerCase();
  if (key === 'b') return '**';
  if (key === 'i') return '*';
  return null;
};

const starsBefore = (text: string, index: number) => {
  let n = 0;
  while (index - n > 0 && text[index - n - 1] === '*') n++;
  return n;
};

const starsAfter = (text: string, index: number) => {
  let n = 0;
  while (text[index + n] === '*') n++;
  return n;
};

// A run of asterisks is bold at two, italic at one, and both at three.
const holds = (run: number, marker: MarkdownMarker) =>
  run === 3 || run === marker.length;

export const toggleMarker = (
  text: string,
  start: number,
  end: number,
  marker: MarkdownMarker,
): MarkdownEdit => {
  const size = marker.length;
  const selected = text.slice(start, end);

  // The selection includes the markers: **word**
  if (
    selected.length > size * 2 &&
    holds(starsAfter(selected, 0), marker) &&
    holds(starsBefore(selected, selected.length), marker)
  ) {
    return {
      text:
        text.slice(0, start) + selected.slice(size, -size) + text.slice(end),
      selectionStart: start,
      selectionEnd: end - size * 2,
    };
  }

  // The markers sit just outside it, or around the caret: **|**
  if (
    holds(starsBefore(text, start), marker) &&
    holds(starsAfter(text, end), marker)
  ) {
    return {
      text: text.slice(0, start - size) + selected + text.slice(end + size),
      selectionStart: start - size,
      selectionEnd: end - size,
    };
  }

  // Wrap it, leaving out any space at either end (a double-click often
  // takes the space after a word), since "**word **" would not read.
  const from = start + (selected.length - selected.trimStart().length);
  const to = Math.max(
    from,
    end - (selected.length - selected.trimEnd().length),
  );

  return {
    text:
      text.slice(0, from) +
      marker +
      text.slice(from, to) +
      marker +
      text.slice(to),
    selectionStart: from + size,
    selectionEnd: to + size,
  };
};

// For a textarea's onKeyDown. True when it was a formatting shortcut, so
// the caller can stop there.
export const handleMarkdownShortcut = (
  e: React.KeyboardEvent<HTMLTextAreaElement>,
  setText: (text: string) => void,
): boolean => {
  const marker = markerForKey(e);
  if (!marker) return false;

  const textarea = e.currentTarget;
  const edit = toggleMarker(
    textarea.value,
    textarea.selectionStart,
    textarea.selectionEnd,
    marker,
  );

  e.preventDefault();
  setText(edit.text);
  // The new value lands on the next render, which puts the caret at the
  // end; put the selection back after it.
  requestAnimationFrame(() => {
    textarea.setSelectionRange(edit.selectionStart, edit.selectionEnd);
  });
  return true;
};
