# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Kronk::PostMarkdown do
  describe 'in TextFormatter' do
    subject { TextFormatter.new(text, markdown: true, preloaded_accounts: [alice]).to_s }

    let(:alice) { Fabricate(:account, username: 'alice') }

    {
      'hello **world**' => '<p>hello <strong>world</strong></p>',
      'hello *world*' => '<p>hello <em>world</em></p>',
      '**a** and *b* and **c**' => '<p><strong>a</strong> and <em>b</em> and <strong>c</strong></p>',
      '*a **b** c*' => '<p><em>a <strong>b</strong> c</em></p>',
      '**x**' => '<p><strong>x</strong></p>',
      '(**bold**)' => '<p>(<strong>bold</strong>)</p>',
      'snake_case_name and _this_' => '<p>snake_case_name and _this_</p>',
      '2*3*4 = 24' => '<p>2*3*4 = 24</p>',
      'a lone * here' => '<p>a lone * here</p>',
      '** not bold **' => '<p>** not bold **</p>',
      'a * not italic * b' => '<p>a * not italic * b</p>',
      'foo**bar**baz' => '<p>foo**bar**baz</p>',
      "**no\nbreak**" => '<p>**no<br />break**</p>',
      '**a *b** c*' => '<p><strong>a *b</strong> c*</p>',
      '***x***' => '<p>***x***</p>',
    }.each do |input, expected|
      context "with #{input.inspect}" do
        let(:text) { input }

        it { is_expected.to eq expected }
      end
    end

    context 'with markup inside the markers' do
      let(:text) { '**<script>alert(1)</script>** *&amp;*' }

      it 'escapes it' do
        expect(subject).to eq '<p><strong>&lt;script&gt;alert(1)&lt;/script&gt;</strong> <em>&amp;amp;</em></p>'
      end
    end

    context 'with a URL holding asterisks' do
      let(:text) { 'see https://example.com/*a*/b now' }

      it 'leaves the URL alone' do
        expect(subject).to include 'href="https://example.com/*a*/b"'
        expect(subject).to_not include '<em>'
      end
    end

    context 'with a bold mention and hashtag' do
      let(:text) { '**@alice** and *#kronk*' }

      it 'wraps the whole link' do
        expect(subject).to match(%r{<strong><span class="h-card".*>@<span>alice</span></a></span></strong>})
        expect(subject).to match(%r{<em><a href="[^"]+" class="mention hashtag" rel="tag">#<span>kronk</span></a></em>})
      end
    end

    context 'with a markdown link whose text has markers' do
      let(:text) { '[**x**](https://example.com)' }

      it 'does not read inside the link' do
        expect(subject).to include '>**x**</a>'
      end
    end

    context 'with a list' do
      let(:text) { "Shopping:\n- milk\n- **eggs**\n* bread\n\nThat is all" }

      it 'makes a bulleted list' do
        expect(subject).to eq '<p>Shopping:</p><ul><li>milk</li><li><strong>eggs</strong></li><li>bread</li></ul><p>That is all</p>'
      end
    end

    context 'with dashes that are not a list' do
      let(:text) { "-- Tal\n-5 degrees\n  - indented\n- " }

      it 'leaves them as text' do
        expect(subject).to eq '<p>-- Tal<br />-5 degrees<br />  - indented<br />- </p>'
      end
    end

    context 'with a list item holding markup' do
      let(:text) { '- <b>hi</b>' }

      it 'escapes it' do
        expect(subject).to eq '<ul><li>&lt;b&gt;hi&lt;/b&gt;</li></ul>'
      end
    end

    context 'without the markdown option' do
      subject { TextFormatter.new(text).to_s }

      let(:text) { "**bio**\n- line" }

      it 'renders the text as typed' do
        expect(subject).to eq '<p>**bio**<br />- line</p>'
      end
    end
  end

  describe '.strip' do
    it 'drops bold and italic markers' do
      expect(described_class.strip('**hello** *world*, 2*3*4')).to eq 'hello world, 2*3*4'
    end

    it 'reads star bullets as dashes' do
      expect(described_class.strip("* one\n- two")).to eq "- one\n- two"
    end

    it 'leaves URLs alone' do
      expect(described_class.strip('https://example.com/*a*/b')).to eq 'https://example.com/*a*/b'
    end
  end
end
