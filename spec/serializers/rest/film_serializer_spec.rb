# frozen_string_literal: true

require 'rails_helper'

# docs/spaces/cinema.md, Where you see Cinema: the viewer puts the reactions
# bar and comments on the film's Status.
RSpec.describe REST::FilmSerializer do
  subject { serialized_record_json(film, described_class, options: { scope: owner.user, scope_name: :current_user }) }

  let(:owner) { Fabricate(:user).account }
  let(:film) { Film.create!(owner: owner, title: 'Harvest film', visibility: :public) }

  it 'gives no Status before one is minted' do
    expect(subject['status_id']).to be_nil
  end

  context 'with its Status' do
    let(:status) { Fabricate(:status, account: owner) }

    before { film.update!(status: status) }

    it 'gives the Status id as a string' do
      expect(subject['status_id']).to eq status.id.to_s
    end
  end
end
