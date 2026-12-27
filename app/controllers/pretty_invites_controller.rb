# frozen_string_literal: true

# Kronk invite URLs are pretty: `/@<username>/invite/<code>` (Tal invited
# me → `/@tal/invite/Xk7pQ2mR`). The username shows who invited you; the
# code is the inviter's own invite, so a username alone opens nothing.
# This shim checks the code belongs to the named member and redirects to
# the classic `/invite/<code>` path, where the existing signup flow takes
# over.
#
# Why redirect rather than serve inline: the four-step signup flow
# (welcome → rules → privacy → details) advances through the same
# `/invite/<code>?welcomed=…&accept=…&privacy_accepted=…` URL shape.
# Redirecting once at the front door means the step transitions don't
# need to know about the pretty URL — one code path, not two.
#
# No auth gate: the whole point of an invite link is that a non-member
# follows it. It never creates an invite; members get theirs from
# `GET /api/v1/invites/personal`.
class PrettyInvitesController < ApplicationController
  skip_before_action :require_functional!
  skip_before_action :check_self_destruct!

  def show
    account = Account.find_by(username: params[:account_username], domain: nil)
    return not_found if account.nil? || account.unavailable? || account.user.nil?

    invite = account.user.invites.find_by(code: params[:invite_code])
    return not_found if invite.nil? || !invite.valid_for_use?

    redirect_to public_invite_path(invite_code: invite.code), status: 302
  end
end
