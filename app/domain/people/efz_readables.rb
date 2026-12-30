# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

# Scopes the people whose eFZ data a user may see in lists, filters, exports and the API: herself and
# people in layers with the corresponding permission.
class People::EfzReadables
  HISTORY_PERMISSIONS = [:read_efz_history].freeze
  DATES_PERMISSIONS = [:read_latest_efz, :read_efz_history].freeze

  attr_reader :user

  # Otherwise, general read permissions are sufficient for the dates of the latest eFZ and lists do
  # not have to hide anybody.
  def self.dates_restricted?
    FeatureGate.enabled?("efz.latest_requires_permission")
  end

  def initialize(user)
    @user = user
  end

  # With groups, only the roles in these groups count, so people are not found in the list of a
  # layer because the user has the permission in another one.
  def with_dates(groups: nil)
    return Person.all unless self.class.dates_restricted?

    readable_people(DATES_PERMISSIONS, user_context.efz_history_person_ids, groups)
  end

  # Whether the user may see the dates of people in the group or below because of her roles
  def dates_permitted_in?(group)
    user.root? || !self.class.dates_restricted? ||
      groups_in_layers_or_below(DATES_PERMISSIONS).exists?(lft: group.lft..group.rgt)
  end

  def with_history
    readable_people(HISTORY_PERMISSIONS, user_context.efz_history_person_ids)
  end

  private

  def readable_people(permissions, person_ids, groups = nil)
    return Person.all if user.root?

    Person.where(id: person_ids)
      .or(Person.where(id: people_in_layers_or_below(permissions, groups)))
  end

  def people_in_layers_or_below(permissions, groups)
    roles = Role.where(group_id: groups_in_layers_or_below(permissions).select(:id))
    roles = roles.where(group_id: groups.select(:id)) if groups
    roles.select(:person_id)
  end

  def groups_in_layers_or_below(permissions)
    layer_ids = permissions.flat_map { |p| user_context.permission_layer_ids(p) }.uniq

    Group.where(<<~SQL, layer_ids)
      EXISTS (
        SELECT 1 FROM groups layers
        WHERE layers.id IN (?) AND groups.lft BETWEEN layers.lft AND layers.rgt
      )
    SQL
  end

  def user_context
    @user_context ||= AbilityDsl::UserContext.new(user)
  end
end
