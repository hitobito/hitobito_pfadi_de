# frozen_string_literal: true

#  Copyright (c) 2026-2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

class JsonApi::EfzEinsichtnahmeReadables
  include CanCan::Ability

  def initialize(user)
    can :read, EfzEinsichtnahme, person: People::EfzReadables.new(user).with_history
  end
end
