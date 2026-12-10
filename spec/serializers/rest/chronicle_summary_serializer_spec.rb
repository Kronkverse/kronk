# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/kronikles.md, Views: the feed card shows the Kronikle's own
# cover, else its first picture, else its Series' cover.
RSpec.describe REST::ChronicleSummarySerializer do
  subject { serialized_record_json(chronicle, described_class) }

  let(:owner) { Fabricate(:account) }
  let(:picture) { Fabricate(:media_attachment, account: owner) }
  let(:cover) { Fabricate(:media_attachment, account: owner) }
  let(:series) { ChronicleSeries.create!(owner: owner, title: 'The long walk', cover_media_attachment: cover) }
  let(:body) { 'It rained.' }
  let(:chronicle) { Chronicle.create!(owner: owner, title: 'Harvest story', body: body, visibility: :public, series: series) }

  context 'with its own cover and a picture in the body' do
    let(:own) { Fabricate(:media_attachment, account: owner) }
    let(:body) { "It rained.\n\n![The field](picture:#{picture.id})" }

    before { chronicle.update!(cover_media_attachment: own) }

    it 'gives its own cover' do
      expect(subject['cover_url']).to end_with own.file.url(:small)
    end
  end

  context 'with a picture in the body' do
    let(:body) { "It rained.\n\n![The field](picture:#{picture.id})" }

    it 'gives the picture as the cover' do
      expect(subject['cover_url']).to end_with picture.file.url(:small)
    end
  end

  context 'with no picture' do
    it "gives the Series' cover" do
      expect(subject['cover_url']).to end_with cover.file.url(:small)
    end
  end

  context 'with no picture and no Series' do
    let(:series) { nil }

    it 'gives none' do
      expect(subject['cover_url']).to be_nil
    end
  end
end
