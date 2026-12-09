# frozen_string_literal: true

require 'rails_helper'

# Klot folded into Inflow as Your sacred moon (decisions.md, 2026-12-09).
RSpec.describe 'Klot, folded into Inflow' do
  it 'sends the old Klot addresses to Your sacred moon' do
    {
      '/hub/klot' => '/hub/inflow/moon',
      '/hub/klot/mine' => '/hub/inflow/moon',
      '/hub/klot/circle' => '/hub/inflow/moon/circle',
      '/hub/klot/settings' => '/hub/inflow/settings',
      '/hub/klot/anything' => '/hub/inflow/moon',
    }.each do |from, to|
      get from
      expect(response).to have_http_status(301)
      expect(response).to redirect_to(to)
    end
  end
end
