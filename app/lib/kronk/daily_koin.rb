# frozen_string_literal: true

module Kronk
  # The daily Koin (docs/spaces/kommons.md, Koin and backing; Tal,
  # 2026-12-11). One Koin is released every day, plus whatever members gave
  # back since the last release, and shared among members in proportion to
  # the Koin each holds: what is in their balance and what they have staked
  # on proposals still open.
  #
  # A share is a fraction of a Koin and the ledger is whole Koin, so shares
  # build up per member in millionths (TokenAccrual) and move into the
  # balance one whole Koin at a time, as a `release` transaction. Nothing is
  # lost to rounding: the millionths handed out always add up to the pool.
  module DailyKoin
    module_function

    MICRO = 1_000_000
    # Someone who has not signed in for this long stops receiving until they
    # are back. They keep what they hold; their share goes to everyone else.
    DORMANT_AFTER = 90.days
    # Taken by a release and by a give-back, so a Koin given back while a
    # release is running is counted in exactly one release.
    LOCK_KEY = 20_261_211

    def lock!
      ActiveRecord::Base.connection.execute("SELECT pg_advisory_xact_lock(#{LOCK_KEY})")
    end

    # Release the day's Koin. nil if that day is already released, or there
    # is nobody to share it among (the give-backs then wait for the next one).
    def release!(on: Time.now.utc.to_date)
      ActiveRecord::Base.transaction do
        lock!
        next if TokenRelease.exists?(released_on: on)

        held = holdings
        next if held.empty?

        through = TokenTransaction.maximum(:id).to_i
        pool = (1 + given_back(through)) * MICRO
        shares(pool, held).each { |account_id, micro| accrue!(account_id, micro) }

        TokenRelease.create!(released_on: on, pool_micro: pool, holders: held.size, through_transaction_id: through)
      end
    end

    # Koin given back since the last release.
    def given_back(through)
      since = TokenRelease.maximum(:through_transaction_id).to_i
      -TokenTransaction.given_back.where(id: (since + 1)..through).sum(:amount)
    end

    # { account_id => Koin held } for every member still around: balance
    # plus stakes on proposals that have not returned them yet.
    def holdings
      ids = User.where(disabled: false, current_sign_in_at: DORMANT_AFTER.ago..)
                .joins(:account).merge(Account.local.without_suspended).pluck(:account_id)
      held = TokenBalance.where(account_id: ids).pluck(:account_id, :balance).to_h
      staked = ProposalBacking.where(account_id: ids).joins(:proposal)
                              .where(proposals: { status: Proposal::ACTIVE_STATES }).group(:account_id).sum(:amount)
      held.merge(staked) { |_, balance, stake| balance + stake }.select { |_, koin| koin.positive? }
    end

    # Split the pool by holdings. Everyone gets their share rounded down, and
    # the few millionths left over go one each to the largest remainders, so
    # the shares add up to the pool exactly.
    def shares(pool, held)
      total = held.values.sum
      split = held.to_h { |id, koin| [id, (pool * koin).divmod(total)] }
      left = pool - split.values.sum(&:first)
      lucky = split.sort_by { |id, (_, remainder)| [-remainder, id] }.first(left).to_set(&:first)
      split.to_h { |id, (micro, _)| [id, micro + (lucky.include?(id) ? 1 : 0)] }
    end

    def accrue!(account_id, micro)
      accrual = TokenAccrual.lock.find_or_create_by!(account_id: account_id)
      whole, rest = (accrual.micro + micro).divmod(MICRO)
      accrual.update!(micro: rest)
      Kronk::Tokens.grant!(Account.find(account_id), whole, kind: :release) if whole.positive?
    end

    # What a member has building up, as a fraction of a Koin.
    def accruing(account)
      TokenAccrual.where(account_id: account.id).pick(:micro).to_i / MICRO.to_f
    end
  end
end
