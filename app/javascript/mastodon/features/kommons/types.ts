export interface Proposal {
  id: string;
  title: string;
  summary: string | null;
  body: string;
  node_id: string | null;
  node_label: string | null;
  status: 'open' | 'claimed' | 'actioned' | 'closed' | 'annulled';
  proposal_type: 'small' | 'medium' | 'large';
  categories: string[];
  discussion_status_id: string | null;
  opens_at: string | null;
  outcome_notes: string | null;
  support_count: number;
  challenge_count: number;
  participation_count: number;
  created_at: string;
  task_summary: { open: number; in_progress: number; done: number };
  comments_count: number;
  latest_comment: { username: string; body: string } | null;
  attachments_count: number;
  backing: {
    total: number;
    backers: number;
    rank: number | null;
    my_stake: number;
    my_balance: number | null;
    open: boolean;
  };
  created_by_account: ProposalAccount;
  // The dev on it. Null until claimed; kept after delivery as the record of
  // who built it.
  claimed_by_account: ProposalAccount | null;
  claimed_at: string | null;
  // Where it sits on the Plan while claimed; null otherwise.
  horizon: 'now' | 'next' | 'later' | 'ongoing' | null;
  horizon_note: string | null;
  // Where the work is, from the GitHub pull requests that name it. `stage`
  // is the least advanced PR that finishes it; null when no PR names it.
  build: {
    stage: ProposalBuildStage | null;
    pull_requests: {
      number: number;
      title: string;
      url: string;
      stage: ProposalBuildStage;
      partial: boolean;
      // The release that carried it to main; null until it ships.
      release: string | null;
    }[];
  } | null;
  // Everyone who has joined the claimant on it, in the order they joined.
  joined_accounts: ProposalAccount[];
}

// open on GitHub → merged (on shadow) → marked ready to ship → shipped
// (reached main in a release).
export type ProposalBuildStage = 'open' | 'merged' | 'ready' | 'shipped';

interface ProposalAccount {
  id: string;
  username: string;
  display_name: string;
  avatar: string;
}

// `current_vote`, `vote_summary`, `voters`, `challenges` retired 2026-09-05
// alongside the ProposalSerializer slim — token backing is the sole support
// signal now, no vote UI consumes the vote-model payload.

// `Task` + `BudgetItem` were the payloads for the deleted task_card.tsx /
// budget_item_row.tsx / new_task_form.tsx components — retired 2026-09-05.
// proposal_steps.tsx carries its own local `Task` interface for its narrower
// needs.
