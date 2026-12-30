# frozen_string_literal: true

#  Copyright (c) 2012-2025, Bund der Pfadfinderinnen und Pfadfinder e.V.. This file is part of
#  hitobito_bdp and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_bdp.

class Group::Bezirk < ::Group
  include PfadiDe::LayerGroup

  self.layer = true
  self.event_types = [Event, Event::Course]

  children Group::Stamm,
    Group::Bezirksgeschaeftsstelle,
    Group::GruppierungsspezifischesGremium,
    Group::Bezirksversammlung,
    Group::HeimZeltplatzLiegenschaft,
    Group::Kontakte,
    Group::BezirkArbeitsbereiche,
    Group::Foerderverein

  before_update :update_stamm_landesverband_ids, if: :parent_id_changed?

  ### ROLES

  class Bezirkssprecher < ::Role
    self.permissions = [:layer_and_below_read_details, :contact_data]
    self.two_factor_authentication_enforced = true
    self.sgbviii_required = true
  end

  class BezirkssprecherStv < ::Role
    self.permissions = [:layer_and_below_read_details, :contact_data]
    self.two_factor_authentication_enforced = true
    self.sgbviii_required = true
  end

  class Bezirksschatzmeister < ::Role
    self.permissions = [:layer_and_below_read_details, :contact_data]
    self.two_factor_authentication_enforced = true
    self.sgbviii_required = true
  end

  class BezirksschatzmeisterStv < ::Role
    self.permissions = [:layer_and_below_read_details, :contact_data]
    self.two_factor_authentication_enforced = true
    self.sgbviii_required = true
  end

  class Bezirksbeauftragt < ::Role
    self.permissions = []
    self.sgbviii_required = true
  end

  class ErfassungFuehrungszeugnis < ::Role
    self.permissions = [:layer_and_below_efz, :read_efz_history]
    self.two_factor_authentication_enforced = true
    self.sgbviii_required = true
  end

  class Kassenpruefung < ::Role
    self.permissions = []
  end

  roles Bezirkssprecher,
    BezirkssprecherStv,
    Bezirksschatzmeister,
    BezirksschatzmeisterStv,
    Bezirksbeauftragt,
    ErfassungFuehrungszeugnis,
    Kassenpruefung

  private

  def update_stamm_landesverband_ids
    Group::Stamm.with_deleted.where(parent_id: id)
      .update_all(landesverband_id: PfadiDe::LandesverbandFinder.call(parent)) # rubocop:disable Rails/SkipsModelValidations intentionally update only one attribute
  end
end
