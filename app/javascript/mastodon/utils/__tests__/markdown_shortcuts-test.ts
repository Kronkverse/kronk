import { markerForKey, toggleMarker } from '../markdown_shortcuts';

const key = (k: string, mods: Partial<Record<string, boolean>> = {}) => ({
  key: k,
  ctrlKey: false,
  metaKey: false,
  altKey: false,
  shiftKey: false,
  ...mods,
});

describe('markerForKey', () => {
  it('reads Ctrl+B and Cmd+I', () => {
    expect(markerForKey(key('b', { ctrlKey: true }))).toBe('**');
    expect(markerForKey(key('I', { metaKey: true }))).toBe('*');
  });

  it('ignores plain keys and other chords', () => {
    expect(markerForKey(key('b'))).toBeNull();
    expect(
      markerForKey(key('b', { ctrlKey: true, shiftKey: true })),
    ).toBeNull();
    expect(markerForKey(key('k', { ctrlKey: true }))).toBeNull();
  });
});

describe('toggleMarker', () => {
  it('wraps the selection and keeps it selected', () => {
    expect(toggleMarker('say hello now', 4, 9, '**')).toEqual({
      text: 'say **hello** now',
      selectionStart: 6,
      selectionEnd: 11,
    });
  });

  it('wraps in italic', () => {
    expect(toggleMarker('say hello now', 4, 9, '*').text).toBe(
      'say *hello* now',
    );
  });

  it('leaves a trailing space outside the markers', () => {
    expect(toggleMarker('say hello now', 4, 10, '**')).toEqual({
      text: 'say **hello** now',
      selectionStart: 6,
      selectionEnd: 11,
    });
  });

  it('inserts a pair with the caret between when nothing is selected', () => {
    expect(toggleMarker('ab', 1, 1, '**')).toEqual({
      text: 'a****b',
      selectionStart: 3,
      selectionEnd: 3,
    });
  });

  it('unwraps when the markers are just outside the selection', () => {
    expect(toggleMarker('say **hello** now', 6, 11, '**')).toEqual({
      text: 'say hello now',
      selectionStart: 4,
      selectionEnd: 9,
    });
  });

  it('unwraps when the selection includes the markers', () => {
    expect(toggleMarker('say *hello* now', 4, 11, '*')).toEqual({
      text: 'say hello now',
      selectionStart: 4,
      selectionEnd: 9,
    });
  });

  it('removes an empty pair around the caret', () => {
    expect(toggleMarker('a****b', 3, 3, '**')).toEqual({
      text: 'ab',
      selectionStart: 1,
      selectionEnd: 1,
    });
  });

  it('adds italic to bold, and takes it off again', () => {
    const both = toggleMarker('**hello**', 2, 7, '*');
    expect(both.text).toBe('***hello***');
    expect(
      toggleMarker(both.text, both.selectionStart, both.selectionEnd, '*').text,
    ).toBe('**hello**');
  });

  it('does not read bold as italic', () => {
    expect(toggleMarker('**hello**', 2, 7, '*').text).not.toBe('*hello*');
    expect(toggleMarker('*hello*', 1, 6, '**').text).toBe('***hello***');
  });
});
