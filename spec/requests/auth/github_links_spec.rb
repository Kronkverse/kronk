# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Connecting GitHub' do
  let(:user) { Fabricate(:user) }

  around do |example|
    ClimateControl.modify(GITHUB_LINK_CLIENT_ID: 'client', GITHUB_LINK_CLIENT_SECRET: 'secret') { example.run }
  end

  def stub_github(id: 4242, login: 'octokat')
    stub_request(:post, 'https://github.com/login/oauth/access_token')
      .to_return(status: 200, body: { access_token: 'gho_once' }.to_json, headers: { 'Content-Type' => 'application/json' })
    stub_request(:get, 'https://api.github.com/user')
      .with(headers: { 'Authorization' => 'Bearer gho_once' })
      .to_return(status: 200, body: { id: id, login: login }.to_json, headers: { 'Content-Type' => 'application/json' })
  end

  # Out to GitHub and back, as the browser would: returns the callback response.
  def connect
    get '/auth/github_link'
    state = Rack::Utils.parse_query(URI(response.headers['Location']).query)['state']
    get '/auth/github_link/callback', params: { code: 'abc', state: state }
  end

  it 'sends a signed-out visitor to sign in, and links no one' do
    get '/auth/github_link'

    expect(response).to redirect_to('/auth/sign_in')
  end

  it 'is not there when the server has no GitHub app' do
    sign_in user

    ClimateControl.modify(GITHUB_LINK_CLIENT_ID: nil) { get '/auth/github_link' }

    expect(response).to have_http_status(404)
  end

  it 'sends the member to GitHub asking for no scopes' do
    sign_in user

    get '/auth/github_link'

    location = URI(response.headers['Location'])
    expect(location.host).to eq('github.com')
    query = Rack::Utils.parse_query(location.query)
    expect(query).to include('client_id' => 'client', 'redirect_uri' => end_with('/auth/github_link/callback'))
    expect(query).to_not have_key('scope')
  end

  it 'stores the GitHub id and login, and nothing else' do
    sign_in user
    stub_github

    connect

    expect(response).to redirect_to('/hub/kommons/settings?github=connected')
    expect(Identity.where(user_id: user.id).pluck(:provider, :uid, :login)).to eq([%w(github 4242 octokat)])
  end

  it 'replaces an earlier link rather than keeping two' do
    sign_in user
    Identity.create!(user: user, provider: 'github', uid: '1', login: 'old')
    stub_github

    connect

    expect(Identity.where(user_id: user.id).pluck(:uid)).to eq(['4242'])
  end

  it 'refuses a GitHub account another member has connected' do
    Identity.create!(user: Fabricate(:user), provider: 'github', uid: '4242', login: 'octokat')
    sign_in user
    stub_github

    connect

    expect(response).to redirect_to('/hub/kommons/settings?github=taken')
    expect(Identity.where(user_id: user.id)).to be_empty
  end

  it 'refuses a callback whose state it did not hand out' do
    sign_in user
    stub_github
    get '/auth/github_link'

    get '/auth/github_link/callback', params: { code: 'abc', state: 'forged' }

    expect(response).to redirect_to('/hub/kommons/settings?github=failed')
    expect(Identity.where(user_id: user.id)).to be_empty
  end

  it 'fails quietly when GitHub gives no token' do
    sign_in user
    stub_request(:post, 'https://github.com/login/oauth/access_token')
      .to_return(status: 200, body: { error: 'bad_verification_code' }.to_json, headers: { 'Content-Type' => 'application/json' })

    connect

    expect(response).to redirect_to('/hub/kommons/settings?github=failed')
  end

  describe 'the settings API' do
    let(:token)   { Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'read write') }
    let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }

    it 'says whether GitHub is connected, and disconnects it' do
      get '/api/v1/kommons/github_link', headers: headers
      expect(response.parsed_body).to eq('configured' => true, 'linked' => false, 'login' => nil)

      Identity.create!(user: user, provider: 'github', uid: '4242', login: 'octokat')
      get '/api/v1/kommons/github_link', headers: headers
      expect(response.parsed_body).to include('linked' => true, 'login' => 'octokat')

      delete '/api/v1/kommons/github_link', headers: headers
      expect(response.parsed_body).to include('linked' => false)
      expect(Identity.where(user_id: user.id)).to be_empty
    end
  end
end
