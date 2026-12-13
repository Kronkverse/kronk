# frozen_string_literal: true

# Kronk::PostMarkdown — the little markdown a local post understands:
# **bold**, *italic*, and lines starting "- " or "* " as a bulleted list.
#
# Deliberately strict, so ordinary text is left alone: a marker must sit on
# one line, hug its words (no space just inside it) and not touch a letter or
# digit outside it, so snake_case, 2*3*4 and a lone asterisk stay as typed.
# Markers inside a link, mention or hashtag are never read; a span may wrap
# one whole. TextFormatter calls this for posts; PlainTextFormatter strips
# the markers so plain-text summaries read like the post.
module Kronk
  module PostMarkdown
    MASK = "\u{FFFC}" # object replacement character: not a space, star or letter

    BOLD_RE   = /(?<![[:alnum:]_*])\*\*(?=[^\s*])[^\n]*?[^\s*]\*\*(?![[:alnum:]_*])/
    ITALIC_RE = /(?<![[:alnum:]_*])\*(?=[^\s*])(?:[^\n]*?[^\s*])?\*(?![[:alnum:]_*])/

    LIST_ITEM_RE = /\A[-*] (?=\S)/
    LIST_LINE_RE = /^[-*] \S/

    module_function

    # Where the inline markers are in text, as { index => [length, tag] }.
    # Tags are :strong_open, :strong_close, :em_open, :em_close.
    # entities are TextFormatter's (links, mentions, hashtags), whose text
    # is masked so nothing inside them is read as a marker.
    def markers(text, entities)
      masked = text.dup
      entities.each do |entity|
        first, last = entity[:indices]
        masked[first...last] = MASK * (last - first)
      end

      result = {}
      bold   = spans(masked, BOLD_RE)
      bold.each do |first, last|
        masked[first, 2] = MASK * 2
        masked[last - 2, 2] = MASK * 2
        result[first] = [2, :strong_open]
        result[last - 2] = [2, :strong_close]
      end

      spans(masked, ITALIC_RE).each do |first, last|
        next if bold.any? { |b_first, b_last| (b_first < first && first < b_last) != (b_first < last && last < b_last) }

        result[first] = [1, :em_open]
        result[last - 1] = [1, :em_close]
      end

      result
    end

    TAGS = {
      strong_open: '<strong>',
      strong_close: '</strong>',
      em_open: '<em>',
      em_close: '</em>',
    }.freeze

    # text[from...to] escaped, with any markers in it turned into tags.
    def escape_with_markers(text, from, to, markers)
      out = +''
      index = from
      markers.keys.select { |position| position >= from && position < to }.sort.each do |position|
        length, tag = markers[position]
        out << ERB::Util.h(text[index...position]) << TAGS[tag]
        index = position + length
      end
      out << ERB::Util.h(text[index...to])
    end

    def list?(text)
      text.match?(LIST_LINE_RE)
    end

    # simple_format for a post with a list: blank lines part paragraphs,
    # single newlines are <br />, and a run of "- " / "* " lines is a <ul>.
    # html is the already-escaped, already-linked post, one line per line.
    def blocks(html)
      html.gsub(/\r\n?/, "\n").split(/\n\n+/).map do |paragraph|
        paragraph.split("\n").chunk_while { |a, b| a.match?(LIST_ITEM_RE) == b.match?(LIST_ITEM_RE) }.map do |lines|
          if lines.first.match?(LIST_ITEM_RE)
            "<ul>#{lines.map { |line| "<li>#{line.sub(LIST_ITEM_RE, '')}</li>" }.join}</ul>"
          else
            "<p>#{lines.join('<br />')}</p>"
          end
        end.join
      end.join
    end

    # The text with the bold and italic markers taken out and "* " bullets
    # read as "- ", for plain-text summaries.
    def strip(text)
      return text if text.blank? || !text.include?('*')

      found = markers(text, Extractor.extract_entities_with_indices(text, extract_url_without_protocol: false))
      out = +''
      index = 0
      found.keys.sort.each do |position|
        out << text[index...position]
        index = position + found[position].first
      end
      out << text[index..]
      out.gsub(/^\* (?=\S)/, '- ')
    end

    def spans(text, regex)
      found = []
      text.scan(regex) do
        match = Regexp.last_match
        found << [match.begin(0), match.end(0)]
      end
      found
    end
  end
end
