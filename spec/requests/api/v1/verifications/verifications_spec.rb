# frozen_string_literal: true

require 'rails_helper'

# Verification in two layers (docs/spaces/profile.md, Verification): a Mate's
# Verify on Kronk (purple tick), and a bump between two Anthemos phones that
# both sign (glaucous tick, which replaces the purple).
RSpec.describe 'Verification' do
  let(:alice) { Fabricate(:user) }
  let(:bob)   { Fabricate(:user) }
  let(:carol) { Fabricate(:user) }
  let(:alice_key) { OpenSSL::PKey::EC.generate('prime256v1') }
  let(:bob_key)   { OpenSSL::PKey::EC.generate('prime256v1') }
  let(:alice_link) { link_for(alice, alice_key) }
  let(:bob_link)   { link_for(bob, bob_key) }

  def headers_for(user)
    token = Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read write')
    { 'Authorization' => "Bearer #{token.token}" }
  end

  def link_for(user, key)
    AnthemosLink.create!(account: user.account, device_name: 'Pixel 8', public_key: Base64.strict_encode64(key.public_to_der))
  end

  def sign(key, *parts)
    Base64.strict_encode64(key.sign('SHA256', parts.map(&:to_s).join("\n")))
  end

  def mate!(one, two)
    one.account.follow!(two.account)
    two.account.follow!(one.account)
  end

  def verify!(verifier, verified)
    post '/api/v1/verifications', headers: headers_for(verifier), params: { account_id: verified.account.id }
  end

  # Alice's phone reads Bob's: both sign the same message, Alice posts it.
  def bump!(nonce: SecureRandom.base64(24), at: Time.current.to_i, alice_signs: alice_key, bob_signs: bob_key, link: alice_link)
    parts = ['kronk-bump-v1', link.id, bob_link.id, alice.account.id, bob.account.id, nonce, at]
    post '/api/v1/verifications/bump', headers: headers_for(alice),
                                       params: { link_id: link.id, other_link_id: bob_link.id, nonce: nonce, bumped_at: at,
                                                 signature: sign(alice_signs, *parts), other_signature: sign(bob_signs, *parts) }
  end

  def verification_of(user, as:)
    get "/api/v1/accounts/#{user.account.id}/verifications", headers: headers_for(as)
    response.parsed_body
  end

  describe 'the Kronk layer' do
    it 'lets a Mate verify you, which gives you the purple tick' do
      mate!(alice, bob)
      expect(verification_of(bob, as: alice)).to include('tick' => nil, 'can_verify' => true)

      verify!(alice, bob)

      expect(response).to have_http_status(201)
      seen = verification_of(bob, as: carol)
      expect(seen['tick']).to eq 'kronk'
      expect(seen['kronk']['verifiers'].pluck('id')).to eq [alice.account.id.to_s]
      expect(verification_of(bob, as: alice)).to include('can_verify' => false, 'verified_by_you' => { 'kronk' => true, 'anthemos' => false })
    end

    it 'refuses someone who is not your Mate, and yourself' do
      verify!(carol, bob)
      expect(response.parsed_body['error']).to eq 'not_mates'

      verify!(carol, carol)
      expect(response.parsed_body['error']).to eq 'not_mates'
    end

    it 'takes back only your own, and verifying again renews it' do
      mate!(alice, bob)
      verify!(alice, bob)
      delete "/api/v1/verifications/#{bob.account.id}", headers: headers_for(alice)

      expect(response).to have_http_status(204)
      expect(verification_of(bob, as: carol)['tick']).to be_nil

      verify!(alice, bob)
      expect(verification_of(bob, as: carol)['tick']).to eq 'kronk'
    end
  end

  describe 'the Anthemos layer' do
    it 'records a bump both ways, with its evidence, and its tick replaces the purple' do
      mate!(alice, bob)
      verify!(alice, bob)
      bump!

      expect(response).to have_http_status(201)
      seen = verification_of(bob, as: carol)
      expect(seen['tick']).to eq 'anthemos'
      expect(seen['anthemos']['verifiers'].pluck('id')).to eq [alice.account.id.to_s]
      expect(verification_of(alice, as: carol)['tick']).to eq 'anthemos'
      expect(InPersonBump.last).to have_attributes(reader_account: alice.account, card_account: bob.account,
                                                   reader_public_key: alice_link.public_key, card_public_key: bob_link.public_key)
    end

    it 'refuses a bump the other phone did not sign, or one phone signing for both' do
      bump!(bob_signs: OpenSSL::PKey::EC.generate('prime256v1'))
      expect(response.parsed_body['error']).to eq 'bad_signature'

      bump!(bob_signs: alice_key)
      expect(response.parsed_body['error']).to eq 'bad_signature'
      expect(AccountVerification.count).to eq 0
    end

    it 'refuses a bump sent with someone else’s phone as the reader' do
      bump!(link: link_for(carol, OpenSSL::PKey::EC.generate('prime256v1')))

      expect(response).to have_http_status(404)
    end

    it 'refuses a stale bump and a replayed one' do
      bump!(at: 10.minutes.ago.to_i)
      expect(response.parsed_body['error']).to eq 'stale'

      bump!(nonce: 'n' * 24)
      expect(response).to have_http_status(201)
      bump!(nonce: 'n' * 24)
      expect(response.parsed_body['error']).to eq 'used_nonce'
    end

    it 'refuses a bump with someone who has blocked you' do
      bob.account.block!(alice.account)
      bump!

      expect(response.parsed_body['error']).to eq 'not_available'
    end

    it 'withdraws on its own layer only' do
      mate!(alice, bob)
      verify!(alice, bob)
      bump!
      delete "/api/v1/verifications/#{bob.account.id}", headers: headers_for(alice), params: { layer: 'anthemos' }

      expect(verification_of(bob, as: carol)['tick']).to eq 'kronk'
    end
  end

  describe 'who sees it' do
    it 'leaves out someone the viewer has blocked' do
      mate!(alice, bob)
      verify!(alice, bob)
      carol.account.block!(alice.account)

      expect(verification_of(bob, as: carol)['tick']).to be_nil
    end
  end
end
