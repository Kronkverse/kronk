# frozen_string_literal: true

class PlainTextFormatter
  NEWLINE_TAGS_RE = %r{(<br />|<br>|</p>)+}

  attr_reader :text, :local

  alias local? local

  def initialize(text, local)
    @text  = text
    @local = local
  end

  def to_s
    if local?
      # Kronk: a local post's markdown link reads as its text, the way the
      # post itself shows it, not as `[text](url)`, and its bold and italic
      # markers are dropped (Kronk::PostMarkdown).
      Kronk::PostMarkdown.strip(text)&.gsub(Extractor::MARKDOWN_LINK_RE, '\1')
    else
      begin
        node = Nokogiri::HTML5.fragment(insert_newlines)
      rescue ArgumentError
        # This can happen if one of the Nokogumbo limits is encountered
        # Unfortunately, it does not use a more precise error class
        # nor allows more graceful handling
        return ''
      end

      # Elements that are entirely removed with our Sanitize config
      node.xpath('.//iframe|.//math|.//noembed|.//noframes|.//noscript|.//plaintext|.//script|.//style|.//svg|.//xmp').remove
      node.text.chomp
    end
  end

  private

  def insert_newlines
    text.gsub(NEWLINE_TAGS_RE) { |match| "#{match}\n" }
  end
end
