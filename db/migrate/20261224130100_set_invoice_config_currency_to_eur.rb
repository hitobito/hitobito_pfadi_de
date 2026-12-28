# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

class SetInvoiceConfigCurrencyToEur < ActiveRecord::Migration[8.0]
  # New layers got the default of the core so far
  def up
    execute "UPDATE invoice_configs SET currency = 'EUR' WHERE currency = 'CHF'"
  end
end
