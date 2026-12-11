# frozen_string_literal: true

module Kronk
  # Reads the repo's pull requests from GitHub and records which proposals
  # they build (docs/spaces/kommons.md, GitHub). Pulled from the public repo,
  # so nothing has to push to Kronk and no session needs a token.
  #
  # The rules for which proposals a PR names are bin/release's
  # (`proposal_links`): the ids on a `Proposal:` line and any link to a
  # proposal finish it; a `Part of proposal:` line is one PR of several.
  module GithubPulls
    module_function

    # bin/release's pattern without the domain: no instance in the code.
    PROPOSAL_LINK = %r{/hub/kommons/p/(\d{6,})}
    READY_LABEL   = 'ready to ship'
    SHIPPED_LABEL = 'shipped'
    # Work lands on shadow. A release PR into main quotes the Proposal lines
    # of everything it carries and is not itself the build of any of them.
    BASE = 'shadow'

    def repo
      ENV.fetch('KOMMONS_GITHUB_REPO', 'Kronkverse/kronk')
    end

    # [ids it finishes, ids it is part of]
    def proposal_links(body)
      lines = body.to_s.lines
      finishes = lines.grep_v(/^\s*Part of proposal:/i).flat_map do |line|
        line.match?(/^Proposal:/i) ? line.scan(/\d{6,}/) : line.scan(PROPOSAL_LINK).flatten
      end.uniq
      part = lines.grep(/^\s*Part of proposal:/i).flat_map { |line| line.scan(/\d{6,}/) }.uniq
      [finishes, part - finishes]
    end

    # nil for a PR closed without merging: it built nothing.
    def stage_of(pull)
      labels = pull['labels'].to_a.pluck('name')
      if labels.include?(SHIPPED_LABEL) then 'shipped'
      elsif pull['merged_at'].present? then labels.include?(READY_LABEL) ? 'ready' : 'merged'
      elsif pull['state'] == 'open' then 'open'
      end
    end

    # Takes pull requests as GitHub's REST API lists them. Ids that are not
    # proposals here are skipped: shadow and production have different ones.
    def record!(pulls)
      pulls.each do |pull|
        next unless pull.dig('base', 'ref') == BASE

        stage = stage_of(pull)
        finishes, part = stage ? proposal_links(pull['body']) : [[], []]
        ids = Proposal.where(id: finishes + part).pluck(:id)

        ProposalPullRequest.where(number: pull['number']).where.not(proposal_id: ids).delete_all
        ids.each do |id|
          row = ProposalPullRequest.find_or_initialize_by(proposal_id: id, number: pull['number'])
          row.update!(
            title: pull['title'].to_s,
            author_uid: pull.dig('user', 'id')&.to_s,
            author_login: pull.dig('user', 'login'),
            partial: part.include?(id.to_s),
            stage: stage
          )
        end
      end
    end

    # The most recently updated pull requests, 50 a page. nil when GitHub
    # can't be reached or says no (rate limit): the next run tries again.
    def fetch(page: 1)
      url = "https://api.github.com/repos/#{repo}/pulls?state=all&sort=updated&direction=desc&per_page=50&page=#{page}"
      request = Request.new(:get, url).add_headers('Accept' => 'application/vnd.github+json')
      request.add_headers('Authorization' => "Bearer #{ENV.fetch('GITHUB_TOKEN')}") if ENV['GITHUB_TOKEN'].present?
      request.perform { |res| res.code == 200 ? JSON.parse(res.body_with_limit(8.megabytes)) : nil }
    rescue *Mastodon::HTTP_CONNECTION_ERRORS, Mastodon::Error, JSON::ParserError => e
      Rails.logger.warn { "Kommons: couldn't read pull requests from GitHub: #{e.class}" }
      nil
    end
  end
end
