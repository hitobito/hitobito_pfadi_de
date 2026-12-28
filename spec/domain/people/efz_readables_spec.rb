# frozen_string_literal: true

#  Copyright (c) 2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

require "spec_helper"

describe People::EfzReadables, :restricted_efz do
  let(:member) { people(:member) }
  let(:readables) { described_class.new(user) }
  let(:other) do
    Fabricate(Group::StammGruppePfadfinder::Mitglied.sti_name, group: groups(:mondphoenixe)).person
  end

  # Ensures that lists and single checks yield the same result.
  def expect_dates_readable(person, expected)
    expect(readables.with_dates.exists?(id: person.id)).to be expected
    expect(Ability.new(user).can?(:show_efz_dates, person)).to be expected
  end

  def expect_history_readable(person, expected)
    expect(readables.with_history.exists?(id: person.id)).to be expected
    expect(Ability.new(user).can?(:read, EfzEinsichtnahme.new(person:))).to be expected
  end

  context "with read_latest_efz" do
    let(:user) do
      Fabricate(Group::Landesvorstand::Landesvorsitz.sti_name,
        group: groups(:landesvorstand_bw)).person
    end

    before do
      allow(Group::Landesvorstand::Landesvorsitz).to receive(:permissions)
        .and_return([:layer_and_below_read, :read_latest_efz])
    end

    it "sees dates but no history in own layer and below" do
      expect_dates_readable(member, true)
      expect_history_readable(member, false)
    end

    it "sees nothing in other layers" do
      bayern = Fabricate(Group::Landesverband.sti_name, parent: groups(:root))
      person = Fabricate(Group::Landesverband::Landesmitarbeiter.sti_name, group: bayern).person

      expect_dates_readable(person, false)
    end
  end

  context "with read_efz_history" do
    let(:user) do
      Fabricate(Group::Stamm::ErfassungFuehrungszeugnis.sti_name, group: groups(:adler)).person
    end

    it "sees dates and history in own layer" do
      expect_dates_readable(member, true)
      expect_history_readable(member, true)
    end

    it "sees nothing in other layers" do
      expect_dates_readable(other, false)
      expect_history_readable(other, false)
    end

    it "may filter by date in the layer, its groups and above" do
      [:adler, :pfadfinder, :root].each do |key|
        expect(readables.dates_permitted_in?(groups(key))).to be true
      end
      expect(readables.dates_permitted_in?(groups(:mondphoenixe))).to be false
    end
  end

  context "with general read permissions if the dates are not restricted" do
    before do
      allow(Settings.efz.latest_requires_permission).to receive(:enabled).and_return(false)
    end

    [
      [Group::StammGruppePfadfinder::Leitung, :pfadfinder],
      [Group::Stamm::Stammesmitgliederverwaltung, :adler],
      [Group::Landesverband::Landesmitgliederverwaltung, :baden_wuerttemberg]
    ].each do |role_type, key|
      it "#{role_type} sees the dates wherever she sees the details, but no history" do
        ability = Ability.new(Fabricate(role_type.sti_name, group: groups(key)).person)

        [member, other].each do |person|
          expect(ability.can?(:show_efz_dates, person)).to be ability.can?(:show_details, person)
          expect(ability).not_to be_able_to(:read, EfzEinsichtnahme.new(person:))
        end
        expect(ability).to be_able_to(:show_efz_dates, member)
      end
    end

    it "does not hide anybody in lists" do
      readables = described_class.new(people(:bottom_leader))
      expect(readables.with_dates).to include(member, other)
      expect(readables.dates_permitted_in?(groups(:mondphoenixe))).to be true
      expect(readables.with_history).to eq [people(:bottom_leader)]
    end

    it "does not show the dates to people without read permission" do
      expect(Ability.new(Fabricate(:person))).not_to be_able_to(:show_efz_dates, member)
    end
  end

  context "with general read permissions" do
    let(:user) { people(:bottom_leader) }

    it "sees nothing of others, but everything of herself" do
      expect_dates_readable(member, false)
      expect_history_readable(member, false)
      expect_dates_readable(user, true)
      expect_history_readable(user, true)
    end
  end

  context "as manager" do
    let(:user) do
      PeopleManager.create!(managed: member, manager: Fabricate(:person)).manager.reload
    end

    it "sees dates and history of the managed person" do
      expect_dates_readable(member, true)
      expect_history_readable(member, true)
    end
  end

  context "as root" do
    let(:user) { Fabricate(:person, email: Settings.root_email) }

    it "sees everyone" do
      expect_dates_readable(member, true)
      expect_history_readable(member, true)
    end
  end
end
