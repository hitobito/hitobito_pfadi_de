# frozen_string_literal: true

#  Copyright (c) 2026-2026, BdP and DPSG. This file is part of
#  hitobito_pfadi_de and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_pfadi_de.

require "spec_helper"

describe JsonApi::EfzEinsichtnahmeReadables do
  let(:member) { people(:member) }
  let(:efz) { EfzEinsichtnahme.new(person: member) }

  subject { JsonApi::EfzEinsichtnahmeReadables.new(user) }

  context "with read_efz_history in the layer of the person" do
    let(:user) do
      Fabricate(Group::Stamm::ErfassungFuehrungszeugnis.sti_name, group: groups(:adler)).person
    end

    it { is_expected.to be_able_to(:read, efz) }
  end

  context "with full read permission on person only" do
    let(:user) { people(:stammesverwaltung) }

    it { is_expected.not_to be_able_to(:read, efz) }
  end

  context "for the person herself" do
    let(:user) { member }

    it { is_expected.to be_able_to(:read, efz) }
  end
end
