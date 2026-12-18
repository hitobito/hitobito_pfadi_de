# frozen_string_literal: true

#  Copyright (c) 2012-2026, Jungwacht Blauring Schweiz, Pfadibewegung Schweiz.
#  This file is part of hitobito and licensed under the Affero General Public
#  License version 3 or later. See the COPYING file at the top-level
#  directory or at https://github.com/hitobito/hitobito.

require "spec_helper"

describe RolesController, js: true do
  subject { page }

  let(:group) { groups(:adler_mitglieder) }

  let(:root) { fee_kinds(:top_fee_kind) }
  let!(:other_fee_kind) {
    Fabricate(:fee_kind, parent: root, layer: groups(:baden_wuerttemberg),
      name: "Other Fee Kind")
  }
  let!(:foerder_fee_kind) {
    Fabricate(:fee_kind, layer: groups(:root), name: "Förderbeitragsart",
      role_type: "Group::Mitglieder::Foerdermitgliedschaft")
  }

  def choose_role(role)
    expect(page).to have_css("#role_type_select #role_type")
    find("#role_type_select #role_type").click
    expect(page).to have_css("#role_type_select #role_type option", text: role)
    find("#role_type_select #role_type").find("option", text: role).click
  end

  def choose_fee_kind(fee_kind)
    expect(page).to have_css("select#role_fee_kind_id")
    find("select#role_fee_kind_id").click
    expect(page).to have_css("select#role_fee_kind_id option", text: fee_kind)
    find("select#role_fee_kind_id option", text: fee_kind).click
  end

  describe "create" do
    let(:user) { people(:stammesverwaltung) }
    let(:person) { Fabricate(:person, first_name: "test", last_name: "person", nickname: "") }
    let!(:existing_role) {
      Fabricate(Group::Stamm::Stammesbeauftragt.name, person:,
        group: groups(:adler))
    }

    before do
      sign_in(user)
      visit new_group_role_path(group_id: group, "role[person_id]": person.id)
    end

    it "creates role without fee kind" do
      # To avoid a race condition, first select another role and check for a certain text...
      choose_role("Ordentliche Mitgliedschaft")
      expect(page).to have_content "Beitragsart"
      # ... then choose the actual role and check that text has vanished.
      choose_role("Zweitmitgliedschaft")
      expect(page).not_to have_content "Beitragsart"
      expect do
        first(:button, "Speichern").click
        expect(page).to have_content "Rolle Zweitmitgliedschaft für test person " \
          "in Mitglieder wurde erfolgreich erstellt."
      end.to change { person.roles.count }.by(1)
    end

    it "creates role with default fee kind" do
      choose_role("Ordentliche Mitgliedschaft")
      expect(page).to have_content "Beitragsart"
      expect do
        first(:button, "Speichern").click
        expect(page).to have_content "Rolle Ordentliche Mitgliedschaft für"
        expect(page).to have_content "erfolgreich erstellt"
      end.to change { person.roles.count }.by(1)
      expect(person.roles.last.fee_kind_id).to eq(fee_kinds(:baden_wuerttemberg_kind).id)
    end

    it "creates role with manually selected fee kind" do
      choose_role("Ordentliche Mitgliedschaft")
      expect(page).to have_content "Beitragsart"
      choose_fee_kind("Other Fee Kind")
      expect do
        first(:button, "Speichern").click
        expect(page).to have_content "Rolle Ordentliche Mitgliedschaft für"
        expect(page).to have_content "erfolgreich erstellt"
      end.to change { person.roles.count }.by(1)
      expect(person.roles.last.fee_kind_id).to eq(other_fee_kind.id)
    end

    it "updates fee kind select when type changes" do
      expect(page).not_to have_content "Beitragsart"

      choose_role("Ordentliche Mitgliedschaft")
      expect(page).to have_content "Beitragsart"
      expect(page).to have_content "BaWü Kind"
      expect(page).not_to have_content "Förderbeitragsart"

      choose_role("Fördermitgliedschaft")
      expect(page).not_to have_content "BaWü Kind"
      expect(page).to have_content "Förderbeitragsart"
    end

    it "disables select if the only fee kind is the default" do
      choose_role("Fördermitgliedschaft")
      expect(page).to have_select "Beitragsart", disabled: true, options: ["Förderbeitragsart"]
    end

    context "with a restricted fee kind as only option" do
      let(:user) { people(:admin) }
      let!(:foerder_fee_kind) {
        Fabricate(:fee_kind, layer: groups(:root), name: "Förderbeitragsart", restricted: true,
          role_type: "Group::Mitglieder::Foerdermitgliedschaft")
      }

      it "creates role with the restricted fee kind" do
        choose_role("Fördermitgliedschaft")
        expect(page).to have_select "Beitragsart", disabled: false, options: ["Förderbeitragsart"]
        expect do
          first(:button, "Speichern").click
          expect(page).to have_content "Rolle Fördermitgliedschaft für"
          expect(page).to have_content "erfolgreich erstellt"
        end.to change { person.roles.count }.by(1)
        expect(person.roles.last.fee_kind_id).to eq(foerder_fee_kind.id)
      end
    end
  end

  describe "update" do
    let(:person) { Fabricate(:person) }
    let!(:existing_role) {
      Fabricate(Group::Mitglieder::OrdentlicheMitgliedschaft.name, person:,
        group: groups(:adler_mitglieder))
    }

    before do
      sign_in(people(:stammesverwaltung))
      visit edit_group_role_path(group_id: group, id: existing_role.id)
    end

    it "disables select for fee kind" do
      expect(page).to have_field "Beitragsart", disabled: true
    end

    it "disables select for type if role is a membership role type" do
      expect(page).to have_field "Rolle", disabled: true
    end

    describe "changing role type" do
      let!(:existing_role) {
        Fabricate(Group::Mitglieder::Zweitmitgliedschaft.name, person:,
          group: groups(:adler_mitglieder), created_at: 10.days.ago)
      }

      it "changes to role type with default fee kind" do
        choose_role("Ordentliche Mitgliedschaft")
        expect(page).to have_content "Beitragsart"
        expect do
          first(:button, "Speichern").click
          expect(page).to have_content "Rolle Zweitmitgliedschaft"
          expect(page).to have_content "in Mitglieder zu Ordentliche Mitgliedschaft geändert"
        end.to change { person.roles.with_inactive.count }.by(1)
        expect(person.roles.last.fee_kind_id).to eq(fee_kinds(:baden_wuerttemberg_kind).id)
      end

      it "creates role with manually selected fee kind" do
        choose_role("Ordentliche Mitgliedschaft")
        expect(page).to have_content "Beitragsart"
        choose_fee_kind("Other Fee Kind")
        expect do
          first(:button, "Speichern").click
          expect(page).to have_content "Rolle Zweitmitgliedschaft"
          expect(page).to have_content "in Mitglieder zu Ordentliche Mitgliedschaft geändert"
        end.to change { person.roles.with_inactive.count }.by(1)
        expect(person.roles.last.fee_kind_id).to eq(other_fee_kind.id)
      end

      it "updates fee kind select when type changes" do
        expect(page).not_to have_content "Beitragsart"

        choose_role("Ordentliche Mitgliedschaft")
        expect(page).to have_content "Beitragsart"
        expect(page).to have_content "BaWü Kind"
        expect(page).not_to have_content "Förderbeitragsart"

        choose_role("Fördermitgliedschaft")
        expect(page).not_to have_content "BaWü Kind"
        expect(page).to have_content "Förderbeitragsart"
      end
    end
  end
end
