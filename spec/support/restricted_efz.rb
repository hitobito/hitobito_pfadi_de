# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

# With this tag, the dates of the latest eFZ require :read_latest_efz.
RSpec.configure do |config|
  config.before(:each, :restricted_efz) do
    allow(Settings.efz.latest_requires_permission).to receive(:enabled).and_return(true)
  end
end
