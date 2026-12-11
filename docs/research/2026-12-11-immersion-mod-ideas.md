# Immersion-mods for G.A.M.M.A. – research og ideer

*11. desember 2026*

Mål: finne mod-ideer som øker innlevelsen i G.A.M.M.A., helst noe som ikke er
prøvd før, og som kan lages med det jeg faktisk kan levere: Lua-script, LTX-config,
XML-UI og tekst. Ikke 3D-modeller, animasjoner eller håndlagde teksturer/lyder.

## Kort oppsummert

Topp 5, rangert etter innlevelse × hvor nytt det er × hvor trygt det er å lage:

| # | Mod | Kort | Størrelse | Ny? |
|---|---|---|---|---|
| 1 | **Stalker's Journal** | PDA-dagbok skrevet av karakteren din fra det som faktisk skjer | M | Helt ny |
| 2 | **Radio Intercepts** | Avlytt ekte squad-trafikk og nødrop på fraksjonskanaler | M–L | Helt ny |
| 3 | **Last Words** | Lik bærer PDA-er/lapper med sin egen, ekte historie | M | Ny vri |
| 4 | **Echoes** | Hør ekte kamper i det fjerne, gå og finn åstedet | S–M | Helt ny |
| 5 | **Acquaintances** | NPC-er husker deg. Varsel når en bekjent dør | M | Ny uten LLM |

Deretter: **Wet & Cold** (gjenopplivning av den forlatte *Cold System 01*), **Blood & the Hunt**
(gjenoppliver idéen i Arszis blødningsmod, som GAMMA har slått av), **Dreams & Nightmares**,
**Toxic Rain**-revival, **Rumour Mill** og **Weather-masked hearing**.

**Anbefalt første prosjekt:** fundamentet *Zone Memory* (hendelseslogg + tekstmotor) med
**Stalker's Journal** som første modul. Grunner: den bare observerer og endrer ikke balanse eller
AI (lav krasj- og konfliktrisiko), resultatet er synlig raskt, og samme fundament driver
Last Words, Acquaintances og Dreams senere. Vil du ha en rask gevinst først, er **Echoes** den
minste.

## Slik er ideene vurdert

| Kriterium | Spørsmål |
|---|---|
| **Ny** | Finnes det allerede i GAMMA (sjekket mot `modlist.txt`, 775 linjer) eller som kjent addon? |
| **Gjennomførbar** | Kan det lages kun med script/LTX/XML på Anomaly 1.5.3 + modded exes (xray-monolith)? |
| **Immersion** | Gjør det at Sonen føles mer levende, farlig eller personlig, uten å bli et nytt HUD-element? |
| **GAMMA-vennlig** | Kolliderer det med GAMMA-balanse eller kjente scripts (Stealth Overhaul, AI Rework osv.)? |
| **Ytelse** | Kan det kjøres med lav oppdateringsfrekvens (ikke tunge løkker hver frame)? |

### Hva motoren gir oss (relevant for ideene)

Sjekket i `xray-monolith` (`lua_help_ex.script`, `callbacks_gameobject.script`, `docs/`):

- **`pda_dynamic_tabs.register(...)`** – nye PDA-faner uten å overstyre `pda_16.xml`.
- **`wallmarks_manager():place(...)`** – plasser decals (f.eks. blod) med levetid (TTL) fra script.
- **Monster-kontroll**: `monster_on_combat_action` med `eStatePanic`/`eStateHitted`,
  `set_monster_dest(pos)`, `get_monster_hit_info()` – vi kan få sårede mutanter til å flykte og styre hvor.
- **NPC-callbacks**: `npc_on_critically_wounded`, `npc_on_member_death_reaction`,
  `npc_on_enemy_wounded_or_killed`, `npc_on_weapon_shot_start`, `bullet_on_impact` m.fl.
- **Lyd**: OpenAL EFX-miljøer, doppler, `snd_max_ai_distance_multiplier` (hvor langt AI hører lyder).
- **Vær/miljø**: `level.set_rain_wetness`, `set_weather_smooth`, env-modifiers fra LTX per bane.
- **Squads**: `sim_squad_scripted` har `smart_id`, `assigned_target_id`, `current_target_id`
  – vi vet hvor hver squad er og hvor den skal.
- **DXML/DLTX** – endre XML/LTX fra script uten å overskrive filer (bra for kompatibilitet).

## Nye ideer (fant ingen eksisterende mod som gjør dette)

Størrelse: **S** = liten (ett script, få hundre linjer), **M** = middels (flere script + UI/MCM),
**L** = stor (rammeverk, mye tekst/innhold, mye testing).

### 1. Stalker's Journal – dagboka som skriver seg selv · M ⭐

**Hva:** En ny PDA-fane med en dagbok skrevet i første person av spillerkarakteren. Scriptet
logger hva som faktisk skjer (banebytter, vær, drap per type, nesten-død, emisjoner overlevd,
artefakter funnet, handler, følgesvenner som dør, søvn) og skriver én oppføring per dag i Sonen,
f.eks. ved søvn eller midnatt:

> *Dag 14. Regn hele morgenen på Søppelplassen. To banditter ved bilkirkegården – den ene
> fikk meg nesten. Solgte AK-en til Sidorovitsj for altfor lite. Klarer ikke slutte å tenke på
> blodsugeren i Agroprom-tunnelene.*

Tonen endres med tilstanden: lav psy-helse gir fragmenterte setninger, søvnmangel gir korte og
rotete oppføringer, lange perioder alene gjør teksten mørkere.

**Hvorfor:** Gir spillet en hukommelse. Etter 50 timer har du din egen historie, skrevet av
karakteren din. Ingen HUD, ingen markører – ren innlevelse.

**Hvordan:** Standard Anomaly-callbacks (`npc_on_death_callback`, `actor_on_sleep`,
`actor_on_trade`, `on_level_changing`, `actor_on_hit_callback` osv.) → hendelseslogg i
`save_state`/`load_state`. Tekst bygges fra maler med mange varianter per hendelse og tilstand.
UI via `pda_dynamic_tabs.register`. MCM for hvor ofte og hvor detaljert.

**Finnes fra før?** Nei. Nærmest er *Anomaly Notebook* (spilleren skriver selv) og
*Stalker Notes* (22 faste lore-notater). Ingen auto-genererte dagbøker funnet.

**Risiko:** Kvaliteten står og faller på tekstmalene. De må være mange og gode nok til at det
ikke føles repetitivt. Engelsk først, russisk senere.

### 2. Last Words – døde stalkeres PDA-er forteller sin egen historie · M ⭐

**Hva:** Noen lik bærer en PDA eller lapp med siste meldinger, generert fra *det som faktisk
skjedde med akkurat denne NPC-en*: hvilken squad, hvor de kom fra og skulle (squad-mål), hva
som drepte dem (mutanttype, fraksjon, anomali, emisjon) og hvor lenge siden.

> *«Petro sier hundene kom fra hangaren. Vi skulle til Agroprom før natta. Hvis noen finner
> dette – stashen min er under trappa ved den gamle traktorstasjonen.»*

Av og til peker teksten til en **ekte** stash (via `treasure_manager`), og av og til til
kameraten som overlevde.

**Hvorfor:** Hvert lik blir en liten historie i stedet for en loot-boks. Miljøfortelling uten
nye modeller.

**Hvordan:** Logg squad-bevegelser og dødsårsak når NPC dør (`npc_on_death_callback`,
`squad_on_npc_death`, `sim_squad_scripted`-feltene). Ved looting: legg inn en lesbar note-item
eller «dekrypter»-tekst. Deler tekstmotor med #1 og #6.

**Finnes fra før?** Delvis. *PDA Hacking* (minispill), *NERFS/Anomalous RF Signals* (tilfeldige
faste lore-notater) og *Ultimate Dialogue Expanded* («Found Dead»-replikker). Ingen kobler
teksten til NPC-ens faktiske A-life-historikk.

**Risiko:** GAMMA har mange PDA-/stash-systemer; må ikke ødelegge `Stash Overhaul`-balansen.
Stash-hint bør være sjeldne og konfigurerbare.

### 3. Radio Intercepts – avlytting av ekte squad-trafikk · M–L ⭐

**Hva:** Med en radio/RF-mottaker (eller PDA-nivå) kan du lytte på en fraksjons kanal og få
korte meldinger generert fra **ekte** A-life-tilstand: squads som flytter mellom smart terrains,
squads i kamp, squads utslettet, mutanter observert ved en base, og nødrop fra skadde NPC-er
(`npc_on_critically_wounded`) med ekte posisjon.

> *[Frihet, kanal 3] «Lukash-gruppa går mot Army Warehouses, ETA ti minutter. Hold
> sørporten.»*  
> *[Ukjent] «…blør… kranene ved elva… noen…»*

Militærkanalen er kryptert uten riktig utstyr. Monolith-kanalen er bare uhyggelig.

**Hvorfor:** A-life skjer i dag mest usynlig. Dette gjør den hørbar og gir deg valg: bakholdsangrep,
unngå et område, eller rekke frem til en døende stalker før mutantene.

**Hvordan:** Lavfrekvent løkke (f.eks. hvert 30.–60. sekund) over squads på nåværende og
naboområder: `smart_id`, `assigned_target_id`, `current_target_id`, medlemsantall. Generer
tekst per fraksjon via `dynamic_news_helper`/PDA-meldinger, med anti-spam og prioritering.
Nødrop kobles til callback for kritisk skadde NPC-er.

**Finnes fra før?** Delvis. *Interactive PDA Reports* og *PDA Message Core* gjør
nyhetsstrømmen mer dynamisk, og *Warfare* har fog-of-war for squads. Ingen genererer avlyttet
radiotrafikk fra faktiske squad-mål.

**Risiko:** Spam og ytelse (mange squads). Kompatibilitet med GAMMAs Dynamic News-endringer.
Må ikke bli en «radar» som gjør spillet lettere – meldingene bør være vage og forsinket.

### 4. Echoes – du hører de ekte kampene i det fjerne · S–M

**Hva:** Når NPC-er slåss utenfor vanlig hørselsavstand (online, eller offline-kamp på samme
bane), spilles fjerne skudd og eksplosjoner fra **riktig retning** og med forsinkelse etter
lydens hastighet (~343 m/s). Går du dit, finner du åstedet: lik, tomhylser, kanskje en såret
overlevende.

**Hvorfor:** Dagens fjerne skudd i lydbildet er tilfeldige. Når de er ekte, får lyden mening, og
du lærer å lese Sonen.

**Hvordan:** Lytt på `npc_on_weapon_shot_start`/`bullet_on_impact` (online) og hook offline-
kampsimuleringen. Throttle per område. Bruk eksisterende fjerne skuddlyder fra spillet/GAMMA,
plassert langt unna spilleren i riktig retning med lav volum. Motoren har allerede
avstandsbasert lydforsinkelse (`snd_distance_based_delay_*` i modded exes), så forsinkelsen
får vi gratis hvis lyden spilles på riktig sted.

**Finnes fra før?** Nei. Nærmest er *AlifeTactics* (NPC-er reagerer på skudd de hører) og
generelle distant-gunshot-lydpakker.

**Risiko:** Lite. Må balanseres så det ikke overdøver GAMMAs soundscape (Dark Signal/Shrike).

### 5. Blood & the Hunt – sårede mutanter flykter og legger igjen blodspor · M

**Hva:** En hardt såret mutant flykter i stedet for å kjempe til døden, og etterlater blodspor
du kan følge, tettere jo verre såret den er. Den kollapser til slutt et sted unna, eller når
tilbake til flokken. Med jaktutstyr (GAMMA har Hunting Kit) varer sporene lenger.

**Hvorfor:** Gjør jakt til jakt. Du må bestemme deg: følge sporet inn i skogen i skumringen,
eller la det være.

**Hvordan:** `wallmarks_manager():place()` med TTL langs mutantens posisjon.
`monster_on_combat_action` → `eStatePanic` under en helsegrense, `set_monster_dest` mot nærmeste
mutant-smart. Lavfrekvent oppdatering bare for sårede mutanter i nærheten.

**Finnes fra før?** Delvis: *Arszi's Mutant Bleeding* hadde blodspor (30 sek) og kollaps, men
**GAMMA tømmer det scriptet** (`G.A.M.M.A. Arzsi's Mutants Bleeding Fixes` er en tom fil).
Flukt + sporing + jaktkobling er nytt. Må finne ut *hvorfor* GAMMA slo det av (ytelse? krasj?
balanse?) før vi lager noe lignende.

**Risiko:** Ytelse hvis mange decals. Monster-AI-hacks kan krasje; må testes i spillet.

### 6. Acquaintances – Sonen husker deg · M

**Hva:** NPC-er du har snakket med, handlet med, helbredet eller kjempet sammen med blir
*bekjente*. Møter du dem igjen, hilser de deg ved navn («Bert? Lever du fortsatt?»). En
PDA-liste viser bekjente med sist sett-sted. Dør en bekjent et sted i Sonen, får du beskjed, og
liket med PDA-en ligger der det skjedde.

**Hvorfor:** Gir følelsesmessige bånd til tilfeldige NPC-er, ikke bare til story-karakterer.

**Hvordan:** Lagre NPC-id + navn + fraksjon ved samtale/handel/hjelp. Sjekk med jevne mellomrom
om server-objektet lever. Dialog-replikker via DXML/dialog-hook. Deler hendelseslogg med #1.

**Finnes fra før?** Ikke uten AI. *TALKER*/*TALKER Expanded* gir NPC-er hukommelse via en
LLM (krever API-nøkkel og nett). Dette er en ren script-versjon uten eksterne tjenester.

**Risiko:** GAMMA Dynamic Despawner fjerner NPC-er. Bekjente må eventuelt beskyttes mot
despawn, eller så må vi håndtere at de «forsvinner».

### 7. Wet & Cold – regn, vann og natt kjennes på kroppen · M

**Hva:** Du blir våt i regn uten tak over hodet og når du vasser. Om natten og i kaldt vær blir
du kald. Våt + kald gir dårligere stamina-regenerering, skjelving (litt mer våpensving) og
nysing eller hosting som kan avsløre deg for fiender i nærheten. Du tørker ved bål, innendørs og
i hideout. Drakter har ulik vannbeskyttelse.

**Hvorfor:** Bålet og taket blir viktige, ikke bare lagringspunkter. Været slutter å være
kulisse.

**Hvordan:** Taksjekk med strålekast oppover + `level.rain_factor()`. Kamera-effektorer for
skjelving, eksisterende hostelyder, støy til AI via eksisterende lydsystem. Integrer med GAMMA
Cooking Overhaul (`bind_campfire`).

**Finnes fra før?** Ja, men forlatt. *Cold System 01* (Anomaly 1.5.x) hadde kulde fra vær, regn
med taksjekk, drakttype, varm mat og feber. v0.11 har en Lua-feil i `cold_system.script`, og
forfatteren har sagt at han ikke oppdaterer den. *Hypothermia System* (Dead Air) og *Winter in
Chernobyl* (CoP) ble aldri portet. Ingen GAMMA-kompatibel versjon finnes. Dette er altså en
**gjenopplivning med ny design**, ikke en port.

**Risiko:** Balanse. GAMMA er allerede hard. Bør være mildt og konfigurerbart via MCM.

### 8. Rumour Mill – rykter ved bålet som peker på ekte ting · M–L

**Hva:** Stalkere ved bål deler rykter bygget fra ekte spilltilstand: en stash som faktisk finnes,
et artefakt som spawnet i et anomalifelt etter siste emisjon, en mutantflokk ved et kjent sted,
en squad som forsvant. Noen rykter er feil eller utdaterte, avhengig av hvem som forteller.
Betal med vodka eller sigaretter for bedre rykter.

**Hvorfor:** Gjør samtaler meningsfulle og belønner det å oppsøke folk i stedet for kartet.

**Hvordan:** Dialog-alternativ via DXML. Kandidater hentes fra `treasure_manager`,
anomali-/artefaktdata og squad-data. Pålitelighet etter fraksjon og rang.

**Finnes fra før?** *Dialogues Expanded* (i GAMMA) har faste replikker. Ingen kobling til ekte
tilstand funnet.

**Risiko:** Dialogsystemet er sårbart for konflikter med andre dialog-mods.

### 9. Weather-masked hearing – regn og torden skjuler lyd · S

**Hva:** Kraftig regn, torden og vind reduserer hvor langt AI hører deg. Rolige, klare netter øker
det. Den akustiske motparten til det Stealth Overhaul allerede gjør med *syn*.

**Hvordan:** Juster `snd_max_ai_distance_multiplier` mykt etter `level.rain_factor()`, vind og
klokkeslett.

**Finnes fra før?** Delvis. GAMMAs *Stealth Overhaul* (`xr_combat_ignore.script`) begrenser
kampavstand om natten og i regn, men ikke hørsel.

**Risiko:** Konsollkommandoen er global og påvirker alle AI-lyder. Må testes så det ikke ødelegger
balansen i AI Rework.

### 10. Dreams & Nightmares – du drømmer om dagen du hadde · S–M

**Hva:** Når du sover, får du av og til en kort drøm: svart skjerm, noen linjer tekst og
eksisterende lyder, bygget fra *dine* hendelser (fra #1-loggen). Etter en dag med en blodsuger
tett på eller lav psy-helse blir det mareritt, og du kan våkne for tidlig med dårligere søvn.

> *Tunnelen igjen. Pusten bak deg, men lommelykta viser bare vegg. Du våkner av din egen
> stemme.*

**Hvorfor:** Søvn blir mer enn et tidshopp, og det som skjedde i løpet av dagen, følger deg.

**Hvordan:** Hook søvn (GAMMA Immersive Sleep / `actor_on_sleep`), fade + tekst-UI + eksisterende
lyder. Mareritt kan gi litt psy-tap eller avbrutt søvn (konfigurerbart).

**Finnes fra før?** Ikke i Anomaly. *Summer Zone 2022* (SoC/OGSR) har drømmer under søvn. Ingen
Anomaly-mod kobler drømmer til egne hendelser eller psy-tilstand.

**Risiko:** Lav. Må ikke kollidere med GAMMA Sleep Balance og Immersive Sleep.

### Felles fundament

#1, #2, #6 og #10 deler en **hendelseslogg og tekstmotor** («Zone Memory»). #3 og #4 deler et
**A-life-signal-lag** (hvem er hvor, hvem slåss). Det lønner seg å lage fundamentet én gang og
slippe modene som separate, valgfrie moduler i Bert-Gamma-Suite.

## Gamle eller forlatte mods som er verdt å gjenopplive

Funnet via søk. ModDB og Reddit kunne ikke åpnes direkte herfra, så detaljene kommer fra
søkeresultat-utdrag og er **ikke verifisert i spillet**. Ingen av disse er i GAMMA-listen.

| Mod (plattform) | Hva den gjorde | Status | Kun script? | Vurdering |
|---|---|---|---|---|
| **Cold System 01** (Anomaly) | Kulde fra vær, regn, drakt. Bål og varm mat varmer. Feber. | Lua-feil, forfatter gir ikke support | Ja | → idé #7 |
| **Arszi's Mutant Bleeding** (Anomaly) | Blodspor fra mutanter, kollaps ved kritiske sår | Tømt av GAMMA (ukjent årsak) | Ja | → idé #5, finn først ut hvorfor den er slått av |
| **Toxic Rain 0.3** (Anomaly) | Regn kan bli giftig: stråling og slitasje utendørs, eneste varsel er farge på himmel/regn | Uferdig: artefakter telles ikke, NPC-er immune, nil-feil ved lagring | Ja (script + vær-LTX) | God kandidat: NPC-er som søker ly + PDA-varsel |
| **Mugging System** (Anomaly) | Ran overgitte stalkere (sikt + F), sjanse etter våpen og vinkel, rykte-tap | Usikker versjon. GAMMA har bare den motsatte *Mugging Squads* (Demonized), og den er **deaktivert** | Ja | Rollespill-gevinst, må testes mot GAMMA AI |
| **Addiction Plus 2.0** (Anomaly) | Avhengighet av nikotin, alkohol, morfin, koffein. Abstinens og overdose | Halvveis: nikotin/alkohol virker ikke ifølge kommentarer | Ja | Kolliderer med *GAMMA Vices are free*, lav prioritet |
| **Corpse Fauna** (Anomaly) | Fluer samles på lik etter en stund | Lydfeil (starter umiddelbart) | Delvis | Liten og billig: fluer + lyd, ravner ønsket |
| **Dynamic Stalkers Guards 1.2** (Anomaly) | Sidorovitsj leier vakter for natta | Vakter blir fiendtlige mot militæret | Ja | GAMMA har *xcvb's Guards Spawner*, lav prioritet |
| **Actual Blackjack** (Anomaly) | Kortspill (Otsjko) mot dealer | Utbetalingsfeil | Delvis (tekst-UI) | Kan bli kortspill med stalkere ved bålet |
| **Doctorsoup Dynamic Dialogs** (CoTZ/CoC) | 200+ fraksjons- og kartspesifikke replikker | CoTZ uferdig, ingen Anomaly-port | Ja | Overlapper *Dialogues Expanded* |
| **Living Zone by Skelja** (CoC → 1.5.1) | NPC-er forlater leir for å samle artefakter og slåss | Animasjonsfeil, tung CPU | Delvis | Kolliderer med GAMMA AI og AlifePlus, droppes |
| **Morass NPCs Without Amnesia 2.1.1** | Fiender leter i 3–5 min i stedet for å glemme | Ukjent | Ja | Sjekk overlapp med Stealth Overhaul |
| **Psy Stress / Legacy** (Anomaly) | Konstant psy-tap fra stress | Bare vedlikehold | Ja | Overlapper GAMMA Psy rework |

**Hull ingen har fylt** (søkt etter, ingenting funnet for Anomaly): NPC-er som søker ly for regn,
nødrop du kan svare på (→ #3), mareritt koblet til psy (→ #10), bestikkelser/bompenger ved
sjekkpunkter, begravelse av døde (krever trolig nye props).

## Hva spillere klager på og ønsker seg

Fra ModDB-kommentarer, Steam-tråder og spillpresse. Reddit var blokkert, så dette er ikke
uttømmende. Koblet til ideene over:

| Klage eller ønske | Ideer som svarer på det |
|---|---|
| Sonen føles tom, og hendelser er over før du kommer frem | #3 Radio Intercepts, #4 Echoes |
| NPC-er anerkjenner aldri hvem du er eller hva du har gjort | #6 Acquaintances, #8 Rumour Mill |
| Lore vil man ha som fysiske notater, ikke PDA-oppføringer | #2 Last Words |
| PDA-arkiv og personlig statistikk (kuttet fra STALKER 2) | #1 Stalker's Journal |
| Handlingene dine får ingen varige konsekvenser | #6, #1 (delvis). AlifePlus har hevnsquads |
| PDA og HUD vet for mye | Et designkrav: #3 må være vag og forsinket, ingen nye kartmarkører |
| Mentale påkjenninger er knapt modellert | #10 Dreams & Nightmares (Psy Stress finnes allerede) |
| Mutanter oppfører seg lite overbevisende | #5 Blood & the Hunt |
| Lik forsvinner | Ikke dekket. GAMMA Dynamic Despawner er bevisst valgt for ytelse |

**Advarsel om tone:** noen synes GAMMA allerede er for mye Tarkov. Ideene over prøver derfor å
gi *stemning og fortelling*, ikke flere straffemekanikker eller HUD-elementer.

**Eksisterende rammeverk vi bør kjenne til** (unngå dobbeltarbeid og konflikter):
- *AlifePlus* + *xlibs* (damian_sirbu): reaktiv A-life med hevnsquads og etterforskning.
  Ligger i GAMMA-listen, men er **deaktivert**.
- *AlifeTactics* / *Recon by Fire*: NPC-er reagerer på skudd de ikke ser.
- *TALKER* / *TALKER Expanded*: LLM-generert NPC-dialog med hukommelse. Krever API-nøkkel.
- *PDA Message Core* / *Interactive PDA Reports*: nyere rammeverk for PDA-meldinger.

## Vurdert og forkastet

- **Psykisk stress-måler**: finnes (*Psy Stress*) og overlapper GAMMA Psy rework.
- **Åtseldyr som spiser lik**: AlifePlus har allerede mutanter som jakter på lukten av lik og
  sårede byttedyr.
- **NPC-er som streifer mer** (Living Zone): kolliderer med GAMMA AI Rework, Semi Radiant AI og
  Squad Filler.
- **Matforgiftning og fordøyelse**: kolliderer med xcvb sin Hunger/Thirst/Sleep. GAMMA har
  allerede spoiling-timer for kjøtt.
- **Begravelse, synlig likforråtnelse, nye NPC-modeller og animasjoner**: krever 3D-assets.

## Kilder

Lokalt sjekket:
- GAMMA modliste: `github.com/Grokitach/Stalker_GAMMA` → `G.A.M.M.A/modpack_data/modlist.txt`
- Modded exes / xray-monolith: `github.com/themrdemonized/xray-monolith` → `README.md`,
  `gamedata/scripts/lua_help_ex.script`, `callbacks_gameobject.script`, `pda_dynamic_tabs.script`,
  `docs/env_mods.md`

Nettsider (fra søkeresultater, ikke alle åpnet direkte):
- [Cold System 01](https://www.moddb.com/addons/cold-system-01) ·
  [Hypothermia System for DA](https://www.moddb.com/addons/hypothermia-system-for-da-098b) ·
  [Winter in Chernobyl](https://www.moddb.com/mods/winter-in-chernobyl)
- [Arszi's Mutant Bleeding](https://www.moddb.com/addons/arszis-mutant-bleeding) ·
  [Toxic Rain 0.3](https://www.moddb.com/addons/toxic-rain-03) ·
  [Mugging System](https://www.moddb.com/addons/mugging-system)
- [Addiction Plus](https://www.moddb.com/addons/addiction-plus) ·
  [Psy Stress](https://www.moddb.com/addons/psy-stress) ·
  [Corpse Fauna](https://www.moddb.com/addons/corpse-fauna)
- [Dynamic Stalkers Guards](https://www.moddb.com/mods/stalker-anomaly/addons/dynamic-stalkers-guards-v12) ·
  [Actual Blackjack](https://www.moddb.com/addons/actual-blackjack) ·
  [Doctorsoup Dynamic Dialogs](https://www.moddb.com/addons/doctorsoup-dynamic-dialogs)
- [Living Zone by Skelja](https://www.moddb.com/addons/living-zone-by-skelja-for-coc) ·
  [Morass NPCs Without Amnesia](https://www.moddb.com/addons/morass-npcs-without-amnesia-v211) ·
  [Summer Zone 2022](https://www.moddb.com/news/summer-zone-2022)
- [Anomaly Notebook](https://www.moddb.com/addons/anomaly-notebook) ·
  [Stalker Notes](https://www.moddb.com/addons/stalker-notes) ·
  [PDA Message Core](https://www.moddb.com/addons/pda-message-core) ·
  [Interactive PDA Reports](https://www.moddb.com/addons/interactive-pda-reports-esp-eng) ·
  [PDA Hacking](https://www.moddb.com/addons/pda-hacking)
- [AlifePlus (Nexus)](https://www.nexusmods.com/stalkeranomaly/mods/103) ·
  [AlifePlus (GitHub)](https://github.com/damiansirbu-stalker/AlifePlus) ·
  [AlifeTactics](https://www.moddb.com/addons/alifetactics) ·
  [Recon by Fire](https://www.moddb.com/addons/recon-by-fire) ·
  [TALKER wiki](https://github.com/Mirrowel/TALKER/wiki)
- Spillerklager: [«Is everything supposed to be that empty»](https://www.moddb.com/mods/stalker-anomaly/forum/thread/is-everything-supposed-to-be-that-empty) ·
  [Ultimate Dialogue Expanded](https://www.moddb.com/mods/stalker-anomaly/addons/ultimate-dialogue-expanded) ·
  [STALKER 2 «lack of recognition»](https://steamcommunity.com/app/1643320/discussions/0/4626980894528298930) ·
  [Milspec PDA](https://www.moddb.com/addons/milspec-pda-for-anomaly-151-152-and-gamma) ·
  [STALKER 2 kuttede PDA-funksjoner](https://www.videogamer.com/news/stalker-2-npcs-hide-cut-features-players-been-begging-for) ·
  [«GAMMA for mye Tarkov»](https://steamcommunity.com/app/1643320/discussions/0/4626980689722561553)
