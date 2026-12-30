# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

require "spec_helper"

describe PersonDecorator, :draper_with_helpers do
  let(:person) { Fabricate(:person).decorate }
  # let(:einsichtnehmer) { Fabricate(:person) }
  let(:current_user) { people(:admin) }

  describe "#full_label" do
    context "person with a membership group" do
      let(:person) { people(:member).decorate }
      let(:group) { groups(:adler_mitglieder) }

      it "shows the membership group" do
        expect(person.full_label).to eq "#{people(:member)} (#{group.layer_group})"
      end
    end

    context "person without a membership group" do
      it "falls back to the person's id" do
        expect(person.full_label).to eq "#{person} (#{person.id})"
      end
    end

    context "company" do
      let(:person) do
        Fabricate(:person, company: true, company_name: "Coorp",
          first_name: "Fra", last_name: "Stuck").decorate
      end

      it "shows the company's contact person" do
        expect(person.full_label).to eq "Coorp (Fra Stuck)"
      end
    end
  end

  describe "#latest_efz_einsicht_on" do
    before { allow(person.h).to receive(:can?).and_return(true) }

    it "returns nil when no efz_einsichtnahmen exist" do
      expect(person.latest_efz_einsicht_on).to be_nil
    end

    it "returns latest efz by issued_on" do
      Fabricate(:efz_einsichtnahme,
        person:,
        einsicht_on: 2.week.ago,
        created_at: 2.weeks.ago,
        issued_on: 3.weeks.ago)
      Fabricate(:efz_einsichtnahme,
        person:,
        einsicht_on: 1.weeks.ago,
        created_at: 1.week.ago,
        issued_on: 4.week.ago)

      # Should return the one with later issued_on (1 week ago)
      expect(person.latest_efz_einsicht_on).to include(I18n.l(2.weeks.ago.to_date))
    end
  end

  describe "#roles_short" do
    include_context "with isolated prerequisite registry"

    let(:person) { people(:member).decorate }

    before { Group::Mitglieder::OrdentlicheMitgliedschaft.provides_role :stamm_mitgliedschaft }

    def edit_link(role)
      Capybara::Node::Simple.new(person.roles_short(role.group))
        .find("a[href='/groups/#{role.group_id}/roles/#{role.id}/edit']")
    end

    it "links roles providing prerequisites to their edit page" do
      expect(edit_link(roles(:paying_member))["data-remote"]).to be_nil
    end

    it "edits other roles in a popover" do
      expect(edit_link(roles(:member))["data-remote"]).to eq "true"
    end
  end
end
