# Immersion-mods for G.A.M.M.A. – research og ideer

*11. desember 2026*

Mål: finne mod-ideer som øker innlevelsen i G.A.M.M.A., helst noe som ikke er
prøvd før, og som kan lages med det jeg faktisk kan levere: Lua-script, LTX-config,
XML-UI og tekst. Ikke 3D-modeller, animasjoner eller håndlagde teksturer/lyder.

<!-- SECTION:SUMMARY -->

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

**Finnes fra før?** Delvis og gammelt: *Cold System 01* (uklar status/funksjon) og *Psy Stress*
(nevner våt/kald som stressfaktorer i kommentarer). Ingen fullstendig GAMMA-kompatibel versjon
funnet.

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

### Felles fundament

#1, #2 og #6 deler en **hendelseslogg og tekstmotor** («Zone Memory»). #3 og #4 deler et
**A-life-signal-lag** (hvem er hvor, hvem slåss). Det lønner seg å lage fundamentet én gang og
slippe modene som separate, valgfrie moduler i Bert-Gamma-Suite.

<!-- SECTION:REVIVE -->

<!-- SECTION:PLAYER_WISHES -->

<!-- SECTION:DROPPED -->

<!-- SECTION:SOURCES -->
