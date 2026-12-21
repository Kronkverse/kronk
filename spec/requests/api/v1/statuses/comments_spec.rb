# frozen_string_literal: true

require 'rails_helper'

# DELETE /api/v1/statuses/:status_id/comment (Kommons "Edit comment",
# 2026-12-21): your own comment goes, or stays as removed while it has
# replies so they keep their thread.
RSpec.describe 'API V1 Statuses Comments' do
  let(:user)    { Fabricate(:user) }
  let(:token)   { Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: 'write:statuses') }
  let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }
  let(:post_status) { Fabricate(:status) }
  let(:comment)     { Fabricate(:status, account: user.account, thread: post_status, text: 'Mine is bent') }

  describe 'DELETE /api/v1/statuses/:status_id/comment' do
    it 'deletes a comment nobody has replied to' do
      delete "/api/v1/statuses/#{comment.id}/comment", headers: headers

      expect(response).to have_http_status(200)
      expect(comment.reload.deleted_at).to be_present
    end

    it 'keeps a comment with replies as removed, its words and earlier versions gone', :aggregate_failures do
      reply = Fabricate(:status, thread: comment, text: 'Mine is fine')
      comment.snapshot!(at_time: comment.created_at)
      expect(comment.edits.count).to eq 1

      delete "/api/v1/statuses/#{comment.id}/comment", headers: headers

      expect(response).to have_http_status(200)
      expect(response.parsed_body).to include(comment_removed: true)
      expect(comment.reload).to have_attributes(text: '', deleted_at: nil, comment_removed_at: be_present)
      expect(comment.edits.count).to eq 0
      expect(reply.reload.in_reply_to_id).to eq comment.id
    end

    it "leaves someone else's comment alone" do
      other = Fabricate(:status, thread: post_status)

      delete "/api/v1/statuses/#{other.id}/comment", headers: headers

      expect(response).to have_http_status(404)
      expect(other.reload.deleted_at).to be_nil
    end

    it 'is only for a comment, not a post' do
      own_post = Fabricate(:status, account: user.account)

      delete "/api/v1/statuses/#{own_post.id}/comment", headers: headers

      expect(response).to have_http_status(422)
      expect(own_post.reload.deleted_at).to be_nil
    end
  end
end
