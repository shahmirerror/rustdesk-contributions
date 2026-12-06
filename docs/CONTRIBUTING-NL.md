# Bijdragen aan RustDesk

RustDesk verwelkomt bijdragen van iedereen. Hier zijn de richtlijnen als u denkt 
ons te willen helpen:

## Bijdragen

Bijdragen aan RustDesk of haar afhankelijkheden moeten worden gedaan in de 
vorm van GitHub pull verzoeken. Elk pull verzoek zal worden beoordeeld door 
een core bijdrager (iemand met toestemming om patches te plaatsen) en ofwel 
worden geplaatst in de hoofd structuur of feedback krijgen voor veranderingen 
die nodig zouden zijn. Alle bijdragen zouden dit formaat moeten volgen, 
zelfs die van kernmedewerkers.

Als je aan een onderwerp wilt werken, eis het dan eerst op door commentaar 
te geven op het GitHub onderwerp dat je eraan wilt werken. Dit is om dubbele 
inspanningen van medewerkers aan hetzelfde issue te voorkomen.

## Voordat je aan een wijziging begint

- Vraag voor een nieuwe functie of uitbreiding eerst in een discussie om
  goedkeuring van de beheerders, voordat je met de implementatie begint. Zie het
  [beleid voor goedkeuring van nieuwe functies](https://github.com/rustdesk/rustdesk/discussions/17223).
- Plan end-to-end-tests op echte apparaten voor elk betrokken platform wanneer
  je het gedrag tijdens de uitvoering wijzigt. Reproduceer bij bugfixes het
  probleem op master en controleer de oplossing op die apparaten. Builds,
  unittests en CI vervangen deze tests niet. Zie het
  [beleid voor tests op echte apparaten](https://github.com/rustdesk/rustdesk/discussions/17225).
- Lees het [sjabloon voor pull requests](../.github/pull_request_template.md) voordat je
  je PR voorbereidt. Hierin staan de vereiste testresultaten, schermafbeeldingen
  of video's bij UI-wijzigingen, beoordeling door andere AI-modellen en informatie
  over mogelijke regressies. PR's die uitsluitend vertalingen, documentatie of CI
  betreffen, mogen de onderdelen over tests, AI-beoordeling en regressies overslaan.

## Checklist Pull Aanvragen

- Maak een vertakking vanaf de master tak en, indien nodig, veranker naar de
  huidige master tak voordat je je pull verzoek indient. Als je het niet netjes 
  samenvoegt met master kan je gevraagd worden om je wijzigingen 
  opnieuw op te bouwen.

- Toezeggingen moeten zo klein mogelijk zijn, terwijl er voor gezorgd moet 
  worden dat elke toezegging onafhankelijk correct is (dat wil zeggen, elke 
  toezegging moet compileren en testen doorstaan).

- Toezeggingen moeten vergezeld gaan van een Certificaat van Oorsprong 
  van de Ontwikkelaar (https://developercertificate.org) ondertekening, die aangeeft 
  dat u (en uw werkgever indien van toepassing) akkoord gaat met de 
  voorwaarden van het [project licentie](../LICENCE). 
  In git is dit de `-s` optie van `git commit`

- Als je patch niet beoordeeld wordt of je hebt een specifiek persoon nodig om hem 
  te beoordelen kunt u @-reply een reviewer vragen in het pull verzoek of een
  commentaar, of je kunt om een review vragen via [email](mailto:info@rustdesk.com).

- Tests toevoegen die relevant zijn voor de gerepareerde bug of de nieuwe functie.

Voor specifieke git instructies, zie [GitHub workflow 101](https://github.com/servo/servo/wiki/GitHub-workflow).

## Gedrag

https://github.com/rustdesk/rustdesk/blob/master/docs/CODE_OF_CONDUCT.md

## Communicatie

RustDesk medewerkers bezoeken frequent [Discord](https://discord.gg/nDceKgxnkV).
