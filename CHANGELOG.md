# Hitobito Changelog

## Version 2.10

* `membership_registrations` akzeptiert ein `start_on` für die erstellte Mitgliedschaft (hitobito_bdp#65)
* Beim Ändern von `start_on` und `end_on` einer Mitgliedschaft über das JSON:API gelten dieselben Einschränkungen für rückwirkende Änderungen wie im UI (hitobito_bdp#65)
* SEPA-Lastschriftmandate können für Personen erfasst, eingesehen, widerrufen und über das JSON:API erstellt und gelesen werden. Die Erfassung wird pro Gruppierung aktiviert, die SEPA-Gläubiger-ID wird validiert. Die Zahlungsart einer Person ergibt sich neu aus ihren aktiven Mandaten (hitobito_pfadi_de#135)
* Im eFZ-Antrag-Export-Menü wird nur noch ein einzelner Eintrag angezeigt, der das Dokument automatisch anhand der satzungsgemässen Hauptgruppierung (leading_layer) der Person generiert (hitobito_pfadi_de#143)
* `pfadi_de` spezifische Kontaktkonto-Kategorien (Telefon, E-Mail, Adresse, Social Media) implementiert inkl. eFZ Anschrift auf Gruppen (hitobito_pfadi_de#102)
* Bei Veranstaltungen und Kursen stehen neu die Rollen "Gast" (wie Teilnehmende) und "Verwaltung" (Teil der Leitung) zur Verfügung
* Die satzungsgemässe Hauptgruppierung einer Person kann auf Personenlisten eingeblendet, exportiert und über die API gelesen werden. Die bisherige Hitobito-Hauptgruppe/-Hauptebene heisst neu "Standardgruppe"/"Standardebene" (hitobito_pfadi_de#47)
* Aufnahmeverfahren-Attribute an Personen können auf dem Verlauf-Tab eingesehen werden (hitobito_bdp#27)
* API Keys (ServiceTokens) können nur noch von Benutzern mit Admin-Rechten verwaltet werden. Andere user sehen die API Keys nicht (hitobito_pfadi_de#68)
* eFZ Einsichtnahmen können über das JSON:API aufgelistet, erstellt und gelöscht werden (hitobito_bdp#26)
* Der "Nachrichten"-Tab auf Personenprofilen ist nur noch für die Person selbst und für Admins sichtbar (hitobito_pfadi_de#70)
* Mitgliedschaften können nur eingeschränkt rückwirkend geändert werden, ausser von Admins. (hitobito_pfadi_de#49)
* Rollen können eine Mitgliedschaft voraussetzen. Wird die Mitgliedschaft beendet oder gekürzt, werden die abhängigen Rollen nach einer Bestätigung entsprechend gekürzt oder gelöscht (hitobito_dpsg#27)
* Alle eFZ-Einsichtnahmen mit einsehender Person sind nur noch mit der neuen Berechtigung `read_efz_history` sowie für die Person selbst sichtbar. Ist `efz.latest_requires_permission` aktiviert, braucht es auch für Ausstellungs- und Einsichtsdatum des aktuellen eFZ eine eigene Berechtigung (`read_latest_efz`), sonst reichen dafür die allgemeinen Leserechte. Ob Verwaltende die eFZ-Angaben der von ihnen verwalteten Personen sehen, regelt `efz.managers_have_access` (hitobito_dpsg#38)

## Version 2.9

* Layer spezifische Gruppenattribute (Gründungsdatum, Rechtsform u.a.) können erfasst und über die API gelesen werden (hitobito_pfadi_de#46)
* Beitragsarten können auf Personlisten eingeblendet und exportiert werden (hitobito_pfadi_de#31)
* In den Rechnungseinstellungen können Beitragsarten erfasst und verwaltet werden (hitobito_pfadi_de#15)
* Wenn eine Beitragart archiviert ist, wird sie nicht mehr zur Vererbung angeboten (hitobito_pfadi_de#22)
* Beitragsarten können "rechtebeschränkt" werden, damit diese nur noch von gewissen Rollen zugewiesen werden können (hitobito_pfadi_de#17)
* Zu Beitragsarten können Beitragssätze erfasst und verwaltet werden (hitobito_pfadi_de#19)
* Jeder Rolle mit Beitragsart wird beim Anlegen eine Beitragsart automatisch zugeordnet (hitobito_pfadi_de#16)
* Lesende JSON-API für Beitragsartzen und -sätze inklusive speziell hierfür ausgestellter ServiceTokens kann genutzt werden (hitobito_pfadi_de#20)
