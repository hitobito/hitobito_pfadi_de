# frozen_string_literal: true

#  Copyright (c) 2025-2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

require "spec_helper"

describe PeopleController do
  let(:leader) { people(:stammesverwaltung) }
  let(:group) { groups(:adler) }

  before { sign_in(leader) }

  context "PUT update" do
    it "updates pfadi_de fields" do
      person = people(:member)

      put :update, params: {group_id: groups(:pfadfinder).id, id: person.id, person: {
        pronoun: "sie",
        consent_data_retention: true,
        bank_account_owner: "John Doe",
        iban: "DE00 0000 0000 0000 0000 0",
        bic: "ASDF",
        bank_name: "Finanzinstitut"
      }}
      expect(assigns(:person).pronoun).to eq("sie")
      expect(assigns(:person).consent_data_retention).to be true
      expect(assigns(:person).bank_account_owner).to eq("John Doe")
      expect(assigns(:person).iban).to eq("DE00 0000 0000 0000 0000 0")
      expect(assigns(:person).bic).to eq("ASDF")
      expect(assigns(:person).bank_name).to eq("Finanzinstitut")
    end
  end

  describe "GET#show" do
    render_views
    let(:dom) { Capybara::Node::Simple.new(response.body) }

    before do
      leader.update(pronoun: "sieoderer")
      Group::Mitglieder::OrdentlicheMitgliedschaft.create!(
        person: leader,
        group: groups(:adler_mitglieder),
        start_on: "2019-01-01",
        end_on: "2020-01-01",
        fee_kind: fee_kinds(:baden_wuerttemberg_kind)
      )
    end

    it "displays some of the pfadi_de fields" do
      get :show, params: {group_id: group, id: leader.id}

      expect(dom).to have_text "sieoderer"
      expect(dom).to have_text "01.01.2020"
    end

    describe "eFZ Einsichtnahme Button" do
      it "does not render button if not permitted" do
        get :show, params: {group_id: group.id, id: leader.id}
        expect(dom).not_to have_link "Führungszeugnis erfassen"
      end

      it "does render button if permitted" do
        Fabricate(Group::Stamm::ErfassungFuehrungszeugnis.sti_name, group: groups(:adler), person: leader)
        get :show, params: {group_id: group.id, id: leader.id}
        expect(dom).to have_link "Führungszeugnis erfassen",
          href: new_group_person_efz_einsichtnahme_path(group, leader)
      end
    end

    describe "latest eFZ Einsichtnahme info" do
      let(:einsichtnehmer) { people(:stammesverwaltung) }
      let(:latest_efz_issued_on) { dom.find("dt.muted", text: "eFZ Ausstellungsdatum").send(:parent) }
      let(:latest_efz_einsicht_on) { dom.find("dt.muted", text: "eFZ Einsichtnahme").send(:parent) }

      it "shows nothing when not present" do
        get :show, params: {group_id: group.id, id: leader.id}
        expect { latest_efz_issued_on }.to raise_error(Capybara::ElementNotFound)
        expect { latest_efz_einsicht_on }.to raise_error(Capybara::ElementNotFound)
      end

      it "shows only the dates with general read permissions" do
        Fabricate(:efz_einsichtnahme, einsichtnehmer: Fabricate(:person, last_name: "Prüfer"),
          person: people(:member), issued_on: "20.05.2026", einsicht_on: "29.05.2026")

        get :show, params: {group_id: groups(:pfadfinder).id, id: people(:member).id}

        expect(latest_efz_issued_on).to have_text "20.05.2026"
        expect(latest_efz_einsicht_on).to have_text "29.05.2026"
        expect(dom).not_to have_text "Prüfer"
      end

      it "shows nothing without permission if restricted", :restricted_efz do
        Fabricate(:efz_einsichtnahme, einsichtnehmer: people(:admin), person: people(:member),
          issued_on: "20.05.2026", einsicht_on: "29.05.2026")

        get :show, params: {group_id: groups(:pfadfinder).id, id: people(:member).id}

        expect(dom).not_to have_text "eFZ Ausstellungsdatum"
      end

      it "shows only the dates with read_latest_efz if restricted", :restricted_efz do
        allow(Group::Stamm::Stammesmitgliederverwaltung).to receive(:permissions)
          .and_return([:layer_full, :read_latest_efz])
        Fabricate(:efz_einsichtnahme, einsichtnehmer: Fabricate(:person, last_name: "Prüfer"),
          person: people(:member), issued_on: "20.05.2026", einsicht_on: "29.05.2026")

        get :show, params: {group_id: groups(:pfadfinder).id, id: people(:member).id}

        expect(latest_efz_issued_on).to have_text "20.05.2026"
        expect(latest_efz_einsicht_on).to have_text "29.05.2026"
        expect(dom).not_to have_text "Prüfer"
      end

      it "shows last_efz_issued_on as well as last einsichtnehmer" do
        Fabricate(:efz_einsichtnahme, einsichtnehmer:, person: leader, issued_on: "20.05.2026",
          einsicht_on: "29.05.2026")
        get :show, params: {group_id: group.id, id: leader.id}
        expect(latest_efz_issued_on).to have_text "20.05.2026"
        expect(latest_efz_einsicht_on).to have_text "29.05.2026"
        expect(latest_efz_einsicht_on).to have_link "Some Stammesverwalter", href: person_path(einsichtnehmer)
      end

      context "as the person herself, without any special permission" do
        let(:leader) {
          Fabricate(Group::StammGruppePfadfinder::Mitglied.sti_name, group: groups(:pfadfinder),
            person: Fabricate(:person, gender: "m")).person
        }
        let(:group) { groups(:pfadfinder) }

        it "shows her own latest_efz_issued_on" do
          Fabricate(:efz_einsichtnahme, einsichtnehmer:, person: leader, issued_on: "20.05.2026",
            einsicht_on: "29.05.2026")
          get :show, params: {group_id: group.id, id: leader.id}
          expect(latest_efz_issued_on).to have_text "20.05.2026"
        end
      end

      context "as a manager of the person, without any special permission" do
        let(:leader) {
          Fabricate(Group::StammGruppePfadfinder::Mitglied.sti_name, group: groups(:pfadfinder),
            person: Fabricate(:person, gender: "m")).person
        }
        let(:group) { groups(:pfadfinder) }
        let(:manager) { Fabricate(:person) }

        before do
          PeopleManager.create!(managed: leader, manager:)
          sign_in(manager)
        end

        it "shows the managed person's latest_efz_issued_on" do
          Fabricate(:efz_einsichtnahme, einsichtnehmer:, person: leader, issued_on: "20.05.2026",
            einsicht_on: "29.05.2026")
          get :show, params: {group_id: group.id, id: leader.id}
          expect(latest_efz_issued_on).to have_text "20.05.2026"
        end
      end
    end

    describe "active SEPA mandate" do
      let(:label) { "Zahlungsart" }
      let(:value) { dom.find("dt", text: label).send(:parent) }

      it "is not shown when mandates are not enabled for the layer" do
        get :show, params: {group_id: group.id, id: leader.id}
        expect(dom).not_to have_text label
      end

      context "with mandates enabled for the layer" do
        before do
          group.update!(sepa_mandate_mode: "optional", sepa_creditor_id: "DE98ZZZ09999999999")
        end

        it "shows Überweisung when the person has no active mandate" do
          get :show, params: {group_id: group.id, id: leader.id}
          expect(value).to have_text "Überweisung"
        end

        it "shows Lastschrift when the person has an active mandate" do
          Fabricate(:sepa_mandate, person: leader, group:)
          get :show, params: {group_id: group.id, id: leader.id}
          expect(value).to have_text "Lastschrift"
        end
      end
    end
  end

  describe "GET#show with SEPA mandates tab" do
    render_views
    let(:dom) { Capybara::Node::Simple.new(response.body) }

    it "shows the tab to people who may read the mandates" do
      get :show, params: {group_id: group.id, id: leader.id}
      expect(dom).to have_link "SEPA-Mandate", href: group_person_sepa_mandates_path(group, leader)
    end
  end
end
