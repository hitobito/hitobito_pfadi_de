# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de

module PfadiDe
  module Role
    # Registry and validation for prerequisite roles.
    #
    # A role type declares that it provides a prerequisite category, another
    # role type declares that it depends on prerequisite roles of a category:
    #
    #   class Group::Mitglieder::OrdentlicheMitgliedschaft < ::Role
    #     provides_role :stamm_mitgliedschaft
    #   end
    #
    #   class Group::StammGruppePfadfinder::Mitglied < ::Role
    #     depends_on_role :stamm_mitgliedschaft, scope: :layer, on_uncovered: :cascade
    #   end
    #
    # A dependent role is only valid while its validity period is fully covered
    # by prerequisite roles of the person in the configured scope. Restricting
    # the validity period of a prerequisite role from today on shrinks or
    # deletes the dependent roles accordingly.
    module PrerequisiteRole
      extend ActiveSupport::Concern

      CircularDependencyError = Class.new(StandardError)

      Provider = Data.define(:type, :category)
      Dependency = Data.define(:type, :category, :scope, :validate_past, :on_uncovered)

      SCOPES = %i[layer global].freeze
      ON_UNCOVERED = %i[prevent cascade].freeze
      PERIOD_KEYS = {
        [true, true] => :period,
        [true, false] => :period_open_end,
        [false, true] => :period_open_start,
        [false, false] => :period_unbounded
      }.freeze

      included do
        validate :assert_prerequisite_coverage
        after_save :cascade_restricted_prerequisite, if: :prerequisite_restricted?
        after_destroy :cascade_restricted_prerequisite, if: :prerequisite_removed?
      end

      class_methods do
        # Declares that instances of this role type satisfy prerequisites of the
        # `category`.
        def provides_role(category)
          PrerequisiteRole.register_provider(Provider.new(type: self, category: category.to_sym))
        end

        # Declares that instances of this role type require coverage by
        # prerequisite roles of the `category`.
        #
        # scope:         `:layer` counts only prerequisite roles within the layer
        #                of the role's group, `:global` counts all prerequisite
        #                roles of the person.
        # validate_past: with `false` (default) only the period from today on
        #                must be covered, `true` requires the whole period.
        # on_uncovered:  behavior when the coverage is lost through a change to
        #                a prerequisite role. Only `:cascade` is implemented so
        #                far.
        def depends_on_role(category, scope: :layer, validate_past: false, on_uncovered: :prevent)
          PrerequisiteRole.validate_dependency_options!(scope: scope, on_uncovered: on_uncovered)

          PrerequisiteRole.register_dependency(
            Dependency.new(
              type: self,
              category: category.to_sym,
              scope: scope,
              validate_past: validate_past,
              on_uncovered: on_uncovered
            )
          )
        end

        def dependent_role_configurations
          PrerequisiteRole.dependencies.select { |dependency| dependency.type == self }
        end

        def provided_prerequisite_categories
          PrerequisiteRole.providers.select { |provider| provider.type == self }.map(&:category)
        end
      end

      class << self
        def providers
          @providers ||= []
        end

        def dependencies
          @dependencies ||= []
        end

        def register_provider(provider) = register(providers, provider)

        def register_dependency(dependency) = register(dependencies, dependency)

        def provider_type_names(category)
          providers.select { |e| e.category == category }.map { |e| e.type.sti_name }
        end

        def dependent_configurations(category)
          dependencies.select { |e| e.category == category }
        end

        def validate_dependency_options!(scope:, on_uncovered:)
          assert_known_option!(:scope, scope, SCOPES)
          assert_known_option!(:on_uncovered, on_uncovered, ON_UNCOVERED)
          if on_uncovered == :prevent
            raise NotImplementedError,
              "on_uncovered: :prevent is not implemented"
          end
        end

        private

        def register(entries, entry)
          entries.reject! do |existing|
            existing.type == entry.type && existing.category == entry.category
          end
          entries << entry
          assert_acyclic!(entry.type)
        rescue CircularDependencyError
          entries.delete(entry)
          raise
        end

        def assert_known_option!(name, value, allowed)
          return if allowed.include?(value)

          raise ArgumentError,
            "unknown #{name} #{value.inspect}, expected one of #{allowed.inspect}"
        end

        def assert_acyclic!(type)
          adjacency = dependency_graph
          seen = Set.new
          stack = adjacency[type].dup

          until stack.empty?
            node = stack.pop
            next if seen.include?(node)
            if node == type
              raise CircularDependencyError,
                "circular prerequisite dependency involving #{type}"
            end
            seen << node
            stack.concat(adjacency[node])
          end
        end

        # Edges point from a dependent role type to the role types providing the
        # categories it depends on.
        def dependency_graph
          provider_types = provider_types_by_category

          Hash.new { |hash, key| hash[key] = [] }.tap do |graph|
            dependencies.each do |entry|
              graph[entry.type].concat(provider_types[entry.category])
            end
          end
        end

        def provider_types_by_category
          Hash.new { |hash, key| hash[key] = [] }.tap do |types_by_category|
            providers.each do |entry|
              types_by_category[entry.category] << entry.type
            end
          end
        end
      end

      def prerequisite_coverage(config)
        roles = ::Role.with_inactive
          .where(person_id: person_id, type: PrerequisiteRole.provider_type_names(config.category))
          .where.not(id: id)

        if config.scope == :layer
          roles = roles
            .joins(:group)
            .where(groups: {layer_group_id: group.layer_group_id})
        end

        periods = roles.pluck(:start_on, :end_on).map { |dates| Range.new(*dates) }
        Coverage.new(periods)
      end

      private

      def assert_prerequisite_coverage
        return if person.nil? || group.nil?

        self.class.dependent_role_configurations.each do |config|
          period = Coverage.check_period(self, config.validate_past)
          next if period.nil?

          gap = prerequisite_coverage(config).uncovered_interval(period)
          next if gap.nil?

          add_uncovered_prerequisite_error(config, gap)
        end
      end

      def add_uncovered_prerequisite_error(config, gap)
        in_layer = config.scope == :layer
        error_type = in_layer ? :uncovered_prerequisite_in_layer : :uncovered_prerequisite
        errors.add(:base, error_type,
          roles: prerequisite_role_names(config.category),
          layer: group.layer_group.to_s,
          period: format_prerequisite_period(gap))
      end

      def cascade_restricted_prerequisite
        PfadiDe::Role::DependentRoleCascade.trigger(self)
      end

      def prerequisite_restricted?
        return false if previously_new_record? || self.class.provided_prerequisite_categories.empty?

        start_on_restricted? || end_on_restricted?
      end

      def prerequisite_removed?
        destroyed? &&
          self.class.provided_prerequisite_categories.any? &&
          prerequisite_loss_affects_dependents?(end_on)
      end

      def start_on_restricted?
        saved_change_to_start_on? &&
          start_on.present? &&
          (start_on_before_last_save.nil? || start_on > start_on_before_last_save) &&
          prerequisite_loss_affects_dependents?(start_on - 1)
      end

      def end_on_restricted?
        saved_change_to_end_on? &&
          end_on.present? &&
          (end_on_before_last_save.nil? || end_on < end_on_before_last_save) &&
          prerequisite_loss_affects_dependents?(end_on_before_last_save)
      end

      def prerequisite_loss_affects_dependents?(last_lost_day)
        last_lost_day.nil? || last_lost_day >= Date.current ||
          prerequisite_dependents_validate_past?
      end

      def prerequisite_dependents_validate_past?
        self.class.provided_prerequisite_categories.any? do |category|
          PrerequisiteRole.dependent_configurations(category).any?(&:validate_past)
        end
      end

      def prerequisite_role_names(category)
        connector = I18n.t("role.prerequisite.roles_connector")
        PrerequisiteRole.provider_type_names(category)
          .map { |name| name.constantize.label }
          .to_sentence(two_words_connector: connector, last_word_connector: connector)
      end

      def format_prerequisite_period(range)
        from, to = [range.begin, range.end].map { |date| date && I18n.l(date) }
        I18n.t("role.prerequisite.#{PERIOD_KEYS.fetch([from.present?, to.present?])}", from:, to:)
      end
    end
  end
end
