# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/kollection.md, an Android app's own file.
RSpec.describe 'Kollection app APK API' do
  let(:keeper) { Fabricate(:user) }
  let(:anthemos) { Kollection::SaveApp.new(KollectionApp.new(keeper: keeper.account), actor: keeper.account, params: { name: 'Anthemos', website: 'https://anthemos.example' }).call }
  let(:url) { "/api/v1/kollection/apps/#{anthemos.id}/apk" }

  def headers_for(someone)
    token = Fabricate(:accessible_access_token, resource_owner_id: someone.id, scopes: 'read write')
    { 'Authorization' => "Bearer #{token.token}" }
  end

  it 'takes an APK from the keeper and serves it as an Android package' do
    put url, headers: headers_for(keeper), params: { file: fixture_file_upload('app.apk', 'application/octet-stream') }

    expect(response).to have_http_status(200)
    expect(response.parsed_body['apk']).to include('file_name' => 'app.apk', 'url' => be_present)
    expect(anthemos.reload.apk_content_type).to eq 'application/vnd.android.package-archive'
  end

  it 'refuses a file that is not an APK' do
    put url, headers: headers_for(keeper), params: { file: fixture_file_upload('attachment.jpg', 'image/jpeg') }

    expect(response).to have_http_status(422)
    expect(anthemos.reload.apk).to_not be_present
  end

  it 'takes it off again' do
    put url, headers: headers_for(keeper), params: { file: fixture_file_upload('app.apk', 'application/vnd.android.package-archive') }
    delete url, headers: headers_for(keeper)

    expect(response).to have_http_status(200)
    expect(response.parsed_body['apk']).to be_nil
  end

  it 'is only for the keeper or an admin' do
    put url, headers: headers_for(Fabricate(:user)), params: { file: fixture_file_upload('app.apk', 'application/vnd.android.package-archive') }

    expect(response).to have_http_status(403)
  end
end
