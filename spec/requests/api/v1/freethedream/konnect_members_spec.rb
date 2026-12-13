# frozen_string_literal: true

require 'rails_helper'

# Konnect for everyone in a projekt (Tal, 2026-12-13: "yes open konnect to
# everyone in the projekt"): anyone in it Konnects things to it and turns its
# spaces on; editing it stays its owner's, and someone who isn't its owner
# takes off only the Konnections they made (docs/spaces/freethedream.md).
RSpec.describe 'API V1 FreeTheDream Konnect for members' do
  let(:alice)   { Fabricate(:user) }
  let(:bob)     { Fabricate(:user) }
  let(:cara)    { Fabricate(:user) }
  let!(:doof)   { Freethedream::Project.create!(title: 'Mini Doof', owner: alice.account) }
  let(:piece)   { ArtPiece.create!(owner: bob.account, title: 'Blue study') }

  before do
    Kronk::KornerRegistry.reload!
    doof.add_member!(bob.account)
  end

  def api(user, verb, path, params = {})
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read:statuses write:statuses')
    public_send(verb, "/api/v1#{path}", params: params, headers: { 'Authorization' => "Bearer #{token.token}" }, as: :json)
    response.parsed_body
  end

  def konnect(user, target, params = {})
    api(user, :post, '/attachments', { source_slug: 'freethedream', source_id: doof.id, target_slug: 'art', target_id: target.id, kind: 'link' }.merge(params))
  end

  it 'says who may Konnect, apart from who may edit', :aggregate_failures do
    expect(api(alice, :get, "/freethedream/projects/#{doof.id}")['can']).to include('edit' => true, 'konnect' => true)
    expect(api(bob, :get, "/freethedream/projects/#{doof.id}")['can']).to include('edit' => false, 'konnect' => true)
    expect(api(cara, :get, "/freethedream/projects/#{doof.id}")['can']).to include('edit' => false, 'konnect' => false)
  end

  describe 'turning a space on' do
    it 'lets its owner and anyone in it, and no one else', :aggregate_failures do
      expect(api(alice, :post, "/freethedream/projects/#{doof.id}/spaces", korner: 'albutts')['spaces']).to eq ['albutts']

      body = api(bob, :post, "/freethedream/projects/#{doof.id}/spaces", korner: 'schedule')
      expect(response).to have_http_status(200)
      expect(body['spaces']).to contain_exactly('albutts', 'kalendar', 'schedule')

      api(cara, :post, "/freethedream/projects/#{doof.id}/spaces", korner: 'kuestions')
      expect(response.status).to be_in([403, 404])
      expect(doof.reload.spaces).to_not include('kuestions')
    end

    it 'still keeps Edit to its owner' do
      api(bob, :patch, "/freethedream/projects/#{doof.id}", project: { title: 'Mine now', section_order: %w(kronikles) })

      expect(response).to have_http_status(403)
    end
  end

  describe 'Konnecting to it' do
    it 'lets anyone in it Konnect, and no one else', :aggregate_failures do
      konnect(bob, piece)
      expect(response).to have_http_status(200)
      expect(response.parsed_body['mine']).to be true

      other = ArtPiece.create!(owner: cara.account, title: 'Red study')
      konnect(cara, other)
      expect(response).to have_http_status(403)

      own = ArtPiece.create!(owner: alice.account, title: 'Green study')
      konnect(alice, own)
      expect(response).to have_http_status(200)
    end

    it "doesn't let anyone in it set the projekt's audience" do
      konnect(bob, piece, metadata: { audience: 'same' })

      expect(response).to have_http_status(403)
      expect(KornerAttachment.where(target_slug: 'art')).to_not exist
    end
  end

  describe 'Diskonnecting' do
    let!(:bobs) { KornerAttachment.create!(source_slug: 'freethedream', source_id: doof.id, target_slug: 'art', target_id: piece.id, kind: 'link', created_by_account: bob.account) }
    let!(:alices) do
      own = ArtPiece.create!(owner: alice.account, title: 'Green study')
      KornerAttachment.create!(source_slug: 'freethedream', source_id: doof.id, target_slug: 'art', target_id: own.id, kind: 'link', created_by_account: alice.account)
    end

    it 'tells each person which ones they made' do
      rows = api(bob, :get, '/attachments', source: "freethedream/#{doof.id}").select { |row| row['target_slug'] == 'art' }

      expect(rows.to_h { |row| [row['id'], row['mine']] }).to eq(bobs.id.to_s => true, alices.id.to_s => false)
    end

    it 'lets someone in it take off only what they Konnected', :aggregate_failures do
      api(bob, :delete, "/attachments/#{alices.id}")
      expect(response).to have_http_status(403)

      api(bob, :delete, "/attachments/#{bobs.id}")
      expect(response).to have_http_status(200)
      expect(KornerAttachment.exists?(bobs.id)).to be false
    end

    it 'lets its owner take off anything' do
      api(alice, :delete, "/attachments/#{bobs.id}")

      expect(response).to have_http_status(200)
    end
  end
end
