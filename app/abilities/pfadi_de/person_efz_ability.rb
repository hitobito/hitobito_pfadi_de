# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

# Who may see the dates of the latest eFZ of a person. For all records, see EfzEinsichtnahmeAbility.
module PfadiDe::PersonEfzAbility
  extend ActiveSupport::Concern

  prepended do
    on(Person) do
      permission(:any).may(:show_efz_dates).herself_or_manageds_with_efz_dates
      permission(:read_latest_efz).may(:show_efz_dates).in_same_layer_or_below
      permission(:read_efz_history).may(:show_efz_dates).in_same_layer_or_below

      # Corresponds to :show_details
      permission(:group_read)
        .may(:show_efz_dates)
        .in_same_group_unless_efz_restricted
      permission(:group_and_below_read)
        .may(:show_efz_dates)
        .in_same_group_or_below_unless_efz_restricted
      permission(:layer_read)
        .may(:show_efz_dates)
        .in_same_layer_unless_efz_restricted
      permission(:layer_and_below_read)
        .may(:show_efz_dates)
        .in_same_layer_or_visible_below_unless_efz_restricted
      permission(:layer_and_below_read_details)
        .may(:show_efz_dates)
        .in_same_layer_or_visible_below_unless_efz_restricted
      permission(:see_invisible_from_above)
        .may(:show_efz_dates)
        .in_same_layer_or_below_unless_efz_restricted
    end
  end

  def herself_or_manageds_with_efz_dates
    user_context.efz_dates_person_ids.include?(person.id)
  end

  def in_same_group_unless_efz_restricted
    efz_dates_unrestricted? && in_same_group
  end

  def in_same_group_or_below_unless_efz_restricted
    efz_dates_unrestricted? && in_same_group_or_below
  end

  def in_same_layer_unless_efz_restricted
    efz_dates_unrestricted? && in_same_layer
  end

  def in_same_layer_or_below_unless_efz_restricted
    efz_dates_unrestricted? && in_same_layer_or_below
  end

  def in_same_layer_or_visible_below_unless_efz_restricted
    efz_dates_unrestricted? && in_same_layer_or_visible_below
  end

  private

  def efz_dates_unrestricted? = !People::EfzReadables.dates_restricted?
end
