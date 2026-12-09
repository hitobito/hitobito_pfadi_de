# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de

module DependentRoleCascadesHelper
  IGNORED_PARAMS = %w[authenticity_token _method].freeze

  def format_dependent_role_period(period)
    [period.begin, period.end]
      .map { |date| date ? l(date) : t("role.open_end") }
      .join(" – ")
  end

  # The confirmation form submits the original request again. Rack encodes the nested request
  # parameters with the same names Rails parses them from (e.g. `role[types][Group::Mitglieder]`,
  # `ids[]`), so a hidden field per name and value reproduces the request. All parameters are
  # passed on because the ones needed differ per controller and wagon, e.g. ids, filters and
  # role types for the role lists.
  def dependent_role_cascade_resubmit_fields
    query = Rack::Utils.build_nested_query(request.request_parameters.except(*IGNORED_PARAMS))
    fields = URI.decode_www_form(query).map { |name, value| hidden_field_tag(name, value, id: nil) }
    safe_join(fields)
  end
end
