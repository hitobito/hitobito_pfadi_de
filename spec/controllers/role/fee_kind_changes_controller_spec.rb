# frozen_string_literal: true

#  Copyright (c) 2026-2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

require "spec_helper"

describe Role::FeeKindChangesController do
  let(:leader) { people(:admin) }
  let(:group) { groups(:root) }
  let(:person) { role.person }
  let(:role) { roles(:paying_member) }
  let(:dom) { Capybara::Node::Simple.new(response.body) }

  let!(:youth_kind) {
    Fabricate(:fee_kind, name: "BaWü Jugend", layer: groups(:baden_wuerttemberg),
      parent: fee_kinds(:top_fee_kind))
  }

  before { sign_in(people(:admin)) }

  def enable_change_without_write_permission
    allow(Settings.membership_fees.change_without_write_permission)
      .to receive(:enabled).and_return(true)
  end

  describe "GET#new" do
    it "raises if not authorized" do
      sign_in(Fabricate(:person))
      expect do
        get :new, params: {role_id: role.id}
      end.to raise_error(CanCan::AccessDenied)
    end

    it "redirects if not applicable" do
      get :new, params: {role_id: roles(:member).id}
      expect(response).to redirect_to(group_person_path(roles(:member).group, role.person))
      expect(flash[:alert]).to eq "Rolle ist nicht beitragspflichtig"
    end

    context "with view" do
      render_views

      it "renders role info and form" do
        get :new, params: {role_id: role.id}
        expect(response).to be_successful
        expect(dom).to have_css "h1", text: "Beitragsart ändern"
        expect(dom).to have_css "dd", text: "My Member"
        expect(dom).to have_css "dd", text: "Ordentliche Mitgliedschaft"
        expect(dom).to have_css "dd", text: "BaWü Kind"
        expect(dom).to have_css "dd", text: "01.01.2026"
        expect(dom).to have_select "Beitragsart", options: ["BaWü Kind", "BaWü Jugend"]
        expect(dom).to have_field "Ab"
      end
    end

    context "with assign_restricted_fee_kinds but without write permission" do
      render_views

      before do
        enable_change_without_write_permission
        youth_kind.root.update_columns(restricted: true)
        sign_in(Fabricate(Group::Landesvorstand::Landesschatzmeister.sti_name,
          group: groups(:landesvorstand_bw)).person)
      end

      it "renders form with restricted fee kinds" do
        get :new, params: {role_id: role.id}
        expect(response).to be_successful
        expect(dom).to have_select "Beitragsart", options: ["BaWü Kind", "BaWü Jugend"]
      end

      it "raises without read permission on the person" do
        office = Fabricate(Group::Bundesgeschaeftsstelle.sti_name, parent: groups(:root))
        sign_in(Fabricate(Group::Bundesgeschaeftsstelle::Hauptamtlich.sti_name, group: office).person)

        expect do
          get :new, params: {role_id: role.id}
        end.to raise_error(CanCan::AccessDenied)
      end
    end
  end

  describe "POST#create" do
    let(:model_params) do
      {
        fee_kind_id: youth_kind.id,
        start_on: Time.zone.today
      }
    end

    it "changes fee kind and redirects" do
      expect do
        post :create, params: {role_id: role.id, role_fee_kind_change: model_params}
        expect(response).to redirect_to(group_person_path(role.group, role.person))
        expect(flash[:notice]).to eq "Die Beitragsart der Rolle wurde auf BaWü Jugend geändert."
      end.to change { role.reload.end_on }.to(Time.zone.yesterday)
    end

    it "has information about future fee kind change" do
      change_date = 2.days.from_now.to_date
      model_params[:start_on] = change_date.to_json
      post :create, params: {role_id: role.id, role_fee_kind_change: model_params}
      expect(flash[:notice]).to eq "Die Beitragsart der Rolle wird am #{I18n.l(change_date)} auf BaWü Jugend geändert."
    end

    it "raises if not authorized" do
      sign_in(Fabricate(:person))
      expect do
        post :create, params: {role_id: role.id, role_fee_kind_change: model_params}
      end.to raise_error(CanCan::AccessDenied)
    end

    it "raises if changing to restricted fee_kind without permission" do
      sign_in(people(:stammesverwaltung))
      youth_kind.root.update_columns(restricted: true)
      expect do
        post :create, params: {role_id: role.id, role_fee_kind_change: model_params}
      end.to raise_error(CanCan::AccessDenied)
    end

    context "with assign_restricted_fee_kinds but without write permission" do
      let(:landesvorstand) { groups(:landesvorstand_bw) }
      let(:schatzmeister) do
        Fabricate(Group::Landesvorstand::Landesschatzmeister.sti_name, group: landesvorstand).person
      end
      let(:restricted) { true }

      before do
        enable_change_without_write_permission
        youth_kind.root.update_columns(restricted:)
        sign_in(schatzmeister)
      end

      it "changes to restricted fee kind below own layer" do
        expect(Ability.new(schatzmeister)).not_to be_able_to(:update, role)

        post :create, params: {role_id: role.id, role_fee_kind_change: model_params}

        expect(response).to redirect_to(group_person_path(role.group, role.person))
        expect(Role.where(person:, type: role.type).last.fee_kind).to eq youth_kind
      end

      context "with unrestricted fee kind" do
        let(:restricted) { false }

        it "changes to unrestricted fee kind below own layer" do
          post :create, params: {role_id: role.id, role_fee_kind_change: model_params}

          expect(response).to redirect_to(group_person_path(role.group, role.person))
          expect(Role.where(person:, type: role.type).last.fee_kind).to eq youth_kind
        end
      end

      it "raises in archived group" do
        role.group.update_columns(archived_at: 1.day.ago)

        expect do
          post :create, params: {role_id: role.id, role_fee_kind_change: model_params}
        end.to raise_error(CanCan::AccessDenied)
      end

      it "raises if not enabled" do
        allow(Settings.membership_fees.change_without_write_permission)
          .to receive(:enabled).and_return(false)

        expect do
          post :create, params: {role_id: role.id, role_fee_kind_change: model_params}
        end.to raise_error(CanCan::AccessDenied)
      end

      context "in another Landesverband" do
        let(:landesvorstand) do
          Fabricate(Group::Landesverband.sti_name, parent: groups(:root))
            .children.find_by!(type: Group::Landesvorstand.sti_name)
        end

        it "raises" do
          expect do
            post :create, params: {role_id: role.id, role_fee_kind_change: model_params}
          end.to raise_error(CanCan::AccessDenied)
        end
      end
    end

    it "raises with read permission only" do
      sign_in(Fabricate(Group::Landesvorstand::Landesvorsitz.sti_name,
        group: groups(:landesvorstand_bw)).person)

      expect do
        post :create, params: {role_id: role.id, role_fee_kind_change: model_params}
      end.to raise_error(CanCan::AccessDenied)
    end

    context "retroactively" do
      let(:today) { Date.new(2026, 4, 30) }

      before do
        travel_to(today.noon)
        sign_in(people(:stammesverwaltung))
      end

      def create(start_on)
        post :create, params: {role_id: role.id,
                               role_fee_kind_change: model_params.merge(start_on:)}
      end

      it "changes fee kind if old role ends end_membership_max_days ago" do
        expect { create(today - 31.days) }
          .to change { Role.with_inactive.find(role.id).end_on }.to(today - 32.days)
      end

      it "does not change fee kind if old role would end further in the past" do
        expect { create(today - 32.days) }.not_to change { Role.with_inactive.count }

        expect(response).to have_http_status(:unprocessable_content)
        expect(assigns(:fee_kind_change).errors.full_messages).to eq [
          "Ab darf höchstens 31 Tage in der Vergangenheit liegen"
        ]
      end

      it "changes fee kind further in the past as admin" do
        sign_in(people(:admin))

        expect { create(today - 32.days) }
          .to change { Role.with_inactive.find(role.id).end_on }.to(today - 33.days)
      end
    end

    context "with view" do
      render_views
      it "re-renders form if model is invalid" do
        post :create,
          params: {role_id: role.id, role_fee_kind_change: model_params.except(:fee_kind_id)}
        expect(dom).to have_css ".alert-danger", text: "Beitragsart ist bereits auf der Rolle aktiv"
        expect(dom).to have_field "Ab"
        expect(dom).to have_select "Beitragsart", options: ["BaWü Kind", "BaWü Jugend"]
      end

      it "re-renders form if change is effectively a no-op" do
        post :create, params:
          {role_id: role.id, role_fee_kind_change: model_params.merge(fee_kind_id: role.fee_kind_id)}
        expect(dom).to have_css ".alert-danger", text: "Beitragsart ist bereits auf der Rolle aktiv"
        expect(dom).to have_field "Ab"
        expect(dom).to have_select "Beitragsart", options: ["BaWü Kind", "BaWü Jugend"]
      end
    end
  end
end
