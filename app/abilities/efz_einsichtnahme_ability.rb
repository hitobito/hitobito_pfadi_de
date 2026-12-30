# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

class EfzEinsichtnahmeAbility < AbilityDsl::Base
  include AbilityDsl::Constraints::Group
  include AbilityDsl::Constraints::Person

  on(EfzEinsichtnahme) do
    permission(:read_efz_history).may(:read).in_same_layer_or_below
    permission(:layer_and_below_efz).may(:create).in_same_layer_or_below
    permission(:delete_efz).may(:destroy).all

    permission(:any).may(:read).herself
    if Settings.efz.managers_have_access
      for_self_or_manageds { permission(:any).may(:read).herself }
    end
  end

  def group = subject.group

  def person = subject.person
end
