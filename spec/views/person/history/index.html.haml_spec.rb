# frozen_string_literal: true

#  Copyright (c) 2026-2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

require "spec_helper"

describe "person/history/_roles_table.html.haml" do
  let(:dom) {
    render partial: "person/history/roles_table",
      locals: {id: "roles", title: "Rollen", roles: [role]}
    Capybara::Node::Simple.new(@rendered)
  }

  let(:person) { role.person }
  let(:role) { roles(:paying_member) }

  before do
    assign(:group, role.group)
    allow(view).to receive(:entry).and_return(person.decorate)
    allow(view).to receive(:history_sections_collapsed?).and_return(false)
    allow(controller).to receive(:current_user).and_return(current_user)
  end

  context "as paying member" do
    let(:current_user) { role.person }

    it "renders beitragsart icon without link" do
      expect(dom).to have_css "td", text: "Ordentliche Mitgliedschaft"
      expect(dom).to have_css ".fa-money-bill-1-wave", style: "opacity: 0.5"
      expect(dom).not_to have_link "Beitragsart ändern"
    end
  end

  context "as admin" do
    let(:current_user) { people(:admin) }

    it "renders beitragsart icon without link" do
      expect(dom).to have_css "td", text: "Ordentliche Mitgliedschaft"
      expect(dom).to have_css ".fa-money-bill-1-wave"
      expect(dom).to have_link "Beitragsart ändern", href: new_role_fee_kind_change_path(role)
    end
  end

  context "as Landesschatzmeister with assign_restricted_fee_kinds but without write permission" do
    let(:current_user) do
      Fabricate(Group::Landesvorstand::Landesschatzmeister.sti_name,
        group: groups(:landesvorstand_bw)).person
    end

    it "renders beitragsart link if enabled" do
      allow(Settings.membership_fees.change_without_write_permission)
        .to receive(:enabled).and_return(true)
      expect(dom).to have_link "Beitragsart ändern", href: new_role_fee_kind_change_path(role)
    end

    it "renders beitragsart icon without link if not enabled" do
      expect(dom).not_to have_link "Beitragsart ändern"
    end
  end

  context "as Landesvorsitz with read permission only" do
    let(:current_user) do
      Fabricate(Group::Landesvorstand::Landesvorsitz.sti_name,
        group: groups(:landesvorstand_bw)).person
    end

    it "renders beitragsart icon without link" do
      expect(dom).to have_css ".fa-money-bill-1-wave", style: "opacity: 0.5"
      expect(dom).not_to have_link "Beitragsart ändern"
    end
  end
end
