# frozen_string_literal: true

# GET /api/v1/kommons/shipped
#
# The Plan's Shipped trail: the proposals each release took to main, newest
# release first. The source is config/shipped_proposals.yaml, which
# `bin/release cut` writes and which only reaches this server with the
# release itself, so it lists exactly what members have. Ids that are not
# proposals here are left out (shadow and production hold different ones),
# and so is a release with none left.
class Api::V1::Kommons::ShippedController < Api::BaseController
  before_action :require_user!

  RELEASES = 5
  SHIPPED = Rails.root.join('config', 'shipped_proposals.yaml')

  def index
    shipped = (SHIPPED.exist? && YAML.safe_load_file(SHIPPED)) || {}
    titles = Proposal.where(id: shipped.values.flatten).where.not(status: :annulled).pluck(:id, :title).to_h

    releases = shipped.to_a.reverse.filter_map do |version, ids|
      proposals = Array(ids).filter_map { |id| titles[id.to_i] && { id: id.to_s, title: titles[id.to_i] } }
      { version: version.to_s, proposals: proposals } if proposals.any?
    end

    render json: releases.first(RELEASES)
  end
end
