# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de

module PfadiDe::DependentRoleCascadeConfirmation
  private

  def render_dependent_role_cascade_confirmation(**info_options, &)
    return false unless provides_prerequisites?
    return false if params[:dependent_role_cascade_confirmed].present?

    @dependent_role_changes = PfadiDe::Role::DependentRoleCascade.preview(&)
    return false if @dependent_role_changes.empty?

    if request.format.turbo_stream?
      @dependent_role_cascade_info = t(".dependent_role_cascade_info_html", **info_options)
      render turbo_stream: turbo_stream.append("modal-placeholder",
        partial: "dependent_role_cascades/modal"), status: :unprocessable_content
    else
      head :unprocessable_content
    end
    true
  end

  def dependent_role_cascade_confirmation_rendered?
    @dependent_role_changes.present?
  end
end
