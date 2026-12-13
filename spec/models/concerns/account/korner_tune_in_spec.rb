# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Account::KornerTuneIn do
  let(:account) { Fabricate(:account) }

  describe '#tuned_in_to?' do
    it 'returns true by default (absence = tuned in)' do
      expect(account.tuned_in_to?(:booth)).to be true
    end

    it 'returns false after tune_out!' do
      account.tune_out!(:booth)
      expect(account.tuned_in_to?(:booth)).to be false
    end

    it 'returns true again after tune_in!' do
      account.tune_out!(:booth)
      account.tune_in!(:booth)
      expect(account.tuned_in_to?(:booth)).to be true
    end

    it 'accepts string or symbol slugs interchangeably' do
      account.tune_out!('booth')
      expect(account.tuned_in_to?(:booth)).to be false
      expect(account.tuned_in_to?('booth')).to be false
    end
  end

  describe '#tune_out!' do
    it 'is idempotent — calling twice does not raise or duplicate' do
      account.tune_out!(:booth)
      expect { account.tune_out!(:booth) }.to_not(change { account.korner_tune_outs.count })
    end
  end

  describe '#tuned_in_korner_slugs' do
    before { Kronk::KornerRegistry.reload! }

    it 'returns every korner that is tuned in by default' do
      slugs = account.tuned_in_korner_slugs
      expect(slugs).to include('booth', 'huddle', 'map')
    end

    it 'excludes tuned-out korners' do
      account.tune_out!(:booth)
      expect(account.tuned_in_korner_slugs).to_not include('booth')
    end
  end

  describe 'the korners a new member starts with (feed_projection.tuned_in_by_default: true)' do
    before { Kronk::KornerRegistry.reload! }

    it 'starts a new local account tuned in to those and nothing else' do
      started_with = %w(albutts booth huddle inflow krew map wachuneed)
      core = Kronk::KornerRegistry.all.select(&:core?).map(&:slug)

      expect(account.tuned_in_korner_slugs - core).to match_array(started_with)
    end

    it 'leaves remote accounts alone' do
      remote = Fabricate(:account, domain: 'example.com')
      expect(remote.korner_tune_outs).to be_empty
    end

    it 'can be tuned in to' do
      account.tune_in!(:kommons)
      expect(account.tuned_in_to?(:kommons)).to be true
    end
  end
end
