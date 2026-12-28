# frozen_string_literal: true

#  Copyright (c) 2012-2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

module HitobitoPfadiDe
  class Wagon < Rails::Engine
    include Wagons::Wagon

    # Set the required application version.
    app_requirement ">= 0"

    # Add a load path for this specific wagon
    config.autoload_paths += %W[
      #{config.root}/app/abilities
      #{config.root}/app/domain
      #{config.root}/app/jobs
    ]

    config.to_prepare do # rubocop:disable Metrics/BlockLength
      JobManager.wagon_jobs += [
        PfadiDe::RecalculateLastEntryDatesJob,
        PfadiDe::RecalculateRecentEntryDatesJob
      ]

      # :layer_and_below_efz may manage the SGB VIII eFZ qualifications of people
      Role::Permissions << :layer_and_below_efz << :delete_efz << :assign_restricted_fee_kinds
      Role::Permissions << :read_latest_efz << :read_efz_history

      # additional event/course roles
      [Event, Event::Course].each do |event_type|
        event_type.register_role_type(Event::Role::Guest)
        event_type.register_role_type(Event::Role::Administration)
      end

      # extend application classes here
      Role.include PfadiDe::Role
      Group.prepend PfadiDe::Group
      Person.prepend PfadiDe::Person
      Contactable.include PfadiDe::Contactable
      ServiceToken.prepend PfadiDe::ServiceToken
      MailingList.include PfadiDe::MailingList
      Qualification.prepend PfadiDe::Qualification
      Invoice.include PfadiDe::Shippable
      InvoiceRun.include PfadiDe::Shippable
      Message::Letter.include PfadiDe::Shippable
      InvoiceConfig.include PfadiDe::InvoiceConfig

      Ability.store.register EfzEinsichtnahmeAbility, SepaMandateAbility
      ServiceTokenAbility.include PfadiDe::ServiceTokenAbility
      GroupAbility.prepend PfadiDe::GroupAbility
      PersonAbility.prepend PfadiDe::PersonAbility
      PersonAbility.prepend PfadiDe::PersonEfzAbility
      RoleAbility.prepend PfadiDe::RoleAbility
      EventAbility.prepend PfadiDe::EventAbility
      VariousAbility.include PfadiDe::VariousAbility
      InvoiceAbility.include PfadiDe::InvoiceAbility
      MailingListAbility.include PfadiDe::MailingListAbility
      SubscriptionAbility.include PfadiDe::SubscriptionAbility
      TokenAbility.prepend PfadiDe::ApiScopeAbility
      TokenAbility.prepend PfadiDe::TokenAbility
      DoorkeeperTokenAbility.prepend PfadiDe::ApiScopeAbility
      AbilityDsl::UserContext.include PfadiDe::AbilityDsl::UserContext

      GroupsController.prepend PfadiDe::GroupsController
      PeopleController.prepend PfadiDe::PeopleController
      RolesController.prepend PfadiDe::RolesController
      RolesHelper.prepend PfadiDe::RolesHelper
      Role::List.prepend PfadiDe::Role::List
      Roles::TypeChange.prepend PfadiDe::Roles::TypeChange
      RoleListsController.prepend PfadiDe::RoleListsController
      PeriodInvoiceTemplatesController.prepend PfadiDe::PeriodInvoiceTemplatesController

      Person::HistoryController.prepend PfadiDe::Person::HistoryController

      GroupDecorator.prepend PfadiDe::GroupDecorator
      PersonDecorator.prepend PfadiDe::PersonDecorator
      RoleDecorator.prepend PfadiDe::RoleDecorator

      Contactable::Address.prepend PfadiDe::Contactable::Address

      ContactAccountCategory.include PfadiDe::ContactAccountCategory
      PhoneNumber.home_category_keys = %w[private].freeze

      Wizards::RegisterNewUserWizard.prepend PfadiDe::Wizards::RegisterNewUserWizard
      Wizards::Steps::NewUserForm.prepend PfadiDe::Wizards::Steps::NewUserForm

      PersonResource.prepend PfadiDe::PersonResource
      GroupResource.prepend PfadiDe::GroupResource
      RoleResource.prepend PfadiDe::RoleResource
      SelfRegistrationResource.prepend PfadiDe::SelfRegistrationResource

      Export::Tabular::People::PeopleAddress.prepend PfadiDe::Export::Tabular::People::PeopleAddress
      Export::Tabular::People::PeopleFull.prepend PfadiDe::Export::Tabular::People::PeopleFull
      Export::Tabular::People::PersonRow.prepend PfadiDe::Export::Tabular::People::PersonRow
      Export::Tabular::Groups::Row.prepend PfadiDe::Export::Tabular::Groups::Row
      Export::Pdf::Invoice.runner = Export::Pdf::Invoice::RunnerWithProcessedSubjects

      Dropdown::PeopleExport.prepend PfadiDe::Dropdown::PeopleExport

      NavigationHelper::MAIN.find { _1[:label] == :groups }[:inactive_for].push("fee_kinds")
      NavigationHelper::MAIN.find { _1[:label] == :invoices }[:active_for].push("fee_kinds")

      AbilityDsl::UserContext::GROUP_PERMISSIONS << :layer_and_below_efz
      AbilityDsl::UserContext::LAYER_PERMISSIONS << :layer_and_below_efz
      AbilityDsl::UserContext::GROUP_PERMISSIONS << :read_latest_efz << :read_efz_history
      AbilityDsl::UserContext::LAYER_PERMISSIONS << :read_latest_efz << :read_efz_history
      AbilityDsl::UserContext::GROUP_PERMISSIONS << :assign_restricted_fee_kinds
      AbilityDsl::UserContext::LAYER_PERMISSIONS << :assign_restricted_fee_kinds

      TableDisplay.register_column(Person,
        TableDisplays::People::FeeKindColumn,
        :fee_kind)

      TableDisplay.register_column(Person,
        TableDisplays::People::LeadingLayerColumn,
        :leading_layer)

      TableDisplay.register_column(Person,
        TableDisplays::People::SepaMandateColumn,
        [:payment_method, :sepa_mandate_reference])

      unless Sheet::Person.tabs.any? { |tab| tab.path_method == :group_person_sepa_mandates_path }
        invoices_tab = Sheet::Person.tabs.index { |tab| tab.label_key == "people.tabs.invoices" }
        Sheet::Person.tabs.insert(invoices_tab.to_i + 1,
          Sheet::Tab.new("activerecord.models.sepa_mandate.other",
            :group_person_sepa_mandates_path,
            if: ->(view, group, person) {
              view.can?(:index, SepaMandate.new(person:, group: group.layer_group))
            }))
      end

      TableDisplay.register_column(Person,
        TableDisplays::People::MembershipDateColumn,
        [:entry_date, :exit_date])

      TableDisplay.register_column(Person,
        TableDisplays::ShowDetailsColumn,
        :latest_efz_issued_on)

      TableDisplay.register_column(Person,
        TableDisplays::ShowFullColumn,
        PfadiDe::Contactable::BANK_ACCOUNT_ATTRS + [:consent_data_retention])

      # contact account categories (#4359): the pfadi_de-specific categories
      # listed in the issue (github.com/hitobito/hitobito_pfadi_de/issues/102),
      # covering PhoneNumber/AdditionalEmail/AdditionalAddress for Person.
      require Rails.root.join("db", "seeds", "support", "contact_account_category_seeder.rb")
      relative_target = "../../db/seeds/support/pfadi_de/contact_account_category_seeder.rb"
      load File.expand_path(relative_target, __dir__)
      ContactAccountCategorySeeder.prepend(PfadiDe::ContactAccountCategorySeeder)

      ContactAccountCategoryMigrationJob::LABEL_KEY_MAPPING.deep_merge!({
        "AdditionalAddress" => {"Group" => {mailing_address: ["versandadresse"]}},
        "AdditionalEmail" => {"Person" => {parents_guardians: ["Eltern/Vertretungsberechtigte*r"]}},
        "PhoneNumber" => {"Person" => {private: ["privat"]}}
      })
    end

    initializer "pfadi_de.add_settings" do |_app|
      Settings.add_source!(File.join(paths["config"].existent, "reset-languages.yml"))
      Settings.add_source!(File.join(paths["config"].existent, "settings.yml"))
      Settings.reload!

      if Rails.env.test?
        Rails.application.configure do
          default_url_options.delete(:locale)
        end
      end
    end

    initializer "pfadi_de.add_inflections" do |_app|
      ActiveSupport::Inflector.inflections do |inflect|
        inflect.irregular "rechtsform", "rechtsformen"
        inflect.irregular "stamm_typ", "stamm_typen"
        inflect.irregular "efz_einsichtnahme", "efz_einsichtnahmen"
      end
    end

    private

    def seed_fixtures
      fixtures = root.join("db", "seeds")
      ENV["NO_ENV"] ? [fixtures] : [fixtures, File.join(fixtures, Rails.env)] # rubocop:disable Rails/EnvironmentVariableAccess -- This is initialization
    end
  end
end
