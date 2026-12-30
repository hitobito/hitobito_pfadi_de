# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

module PfadiDe::AbilityDsl::UserContext
  # People whose eFZ dates the user may see independently of the permissions of her roles:
  # herself and her manageds (if enabled).
  def efz_dates_person_ids = efz_history_person_ids

  def efz_history_person_ids
    @efz_history_person_ids ||= [user.id, *efz_managed_ids].compact
  end

  private

  def efz_managed_ids
    Settings.efz.managers_have_access ? user.people_manageds.pluck(:managed_id) : []
  end
end
