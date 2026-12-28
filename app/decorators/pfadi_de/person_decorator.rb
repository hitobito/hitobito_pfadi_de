# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

module PfadiDe::PersonDecorator
  extend ActiveSupport::Concern

  # Show the membership group instead of town/birth year in person picker labels.
  def full_label
    label = to_s
    if company?
      name = full_name
      label << " (#{name})" if name.present?
    else
      label << " (#{person.leading_layer || person.id})"
    end
    label
  end

  def latest_efz_einsicht_on
    einsichtnahme = efz_einsichtnahmen.order(:issued_on, :created_at).last
    return nil unless einsichtnahme
    return h.l(einsichtnahme.einsicht_on) unless h.can?(:read, einsichtnahme)

    modification_info(einsichtnahme.einsicht_on, einsichtnahme.einsichtnehmer, format: :default)
  end

  private

  # Roles providing prerequisites are edited on their page, which confirms the
  # changes of dependent roles.
  def popover_edit_link(function)
    return super if function.class.provided_prerequisite_categories.empty?

    content_tag(:span, class: "ps-1") do
      h.link_to(h.icon(:edit), h.edit_group_role_path(function.group, function),
        title: h.t("global.link.edit"))
    end
  end
end
