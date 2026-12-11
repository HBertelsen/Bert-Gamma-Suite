# Immersion-mods for G.A.M.M.A. – research og ideer

*11. desember 2026*

Mål: finne mod-ideer som øker innlevelsen i G.A.M.M.A., helst noe som ikke er
prøvd før, og som kan lages med det jeg faktisk kan levere: Lua-script, LTX-config,
XML-UI og tekst. Ikke 3D-modeller, animasjoner eller håndlagde teksturer/lyder.

## Kort oppsummert

Topp 5 fra del 1 (egne ideer), rangert etter innlevelse × hvor nytt det er × hvor trygt det er å lage:

| # | Mod | Kort | Størrelse | Ny? |
|---|---|---|---|---|
| 1 | **Stalker's Journal** | PDA-dagbok skrevet av karakteren din fra det som faktisk skjer | M | Helt ny |
| 2 | **Radio Intercepts** | Avlytt ekte squad-trafikk og nødrop på fraksjonskanaler | M–L | Helt ny |
| 3 | **Last Words** | Lik bærer PDA-er/lapper med sin egen, ekte historie | M | Ny vri |
| 4 | **Echoes** | Hør ekte kamper i det fjerne, gå og finn åstedet | S–M | Helt ny |
| 5 | **Acquaintances** | NPC-er husker deg. Varsel når en bekjent dør | M | Ny uten LLM |

Deretter: **Wet & Cold** (gjenopplivning av den forlatte *Cold System 01*), **Blood & the Hunt**
(blodspor finnes i to mods som GAMMA har slått av; flukten og sporingen er nytt), **Dreams & Nightmares**,
**Toxic Rain**-revival, **Rumour Mill** og **Weather-masked hearing**.

### Samlet topp-liste etter del 2 (andre spill)

| # | Mod | Hvorfor høyt | Str. |
|---|---|---|---|
| 1 | **Stalker's Journal** (#1) | Helt ny, lav risiko, fundament for flere moder | M |
| 2 | **Under Fire** (#11) | Endrer hver eneste skuddveksling. Eksisterende addon er bare v0.1 | M |
| 3 | **Radio Intercepts** (#3) | Gjør A-life hørbar | M–L |
| 4 | **Witnesses & Faces** (#12) | Gir drap konsekvenser og maskene en mening | M |
| 5 | **The Zone Is Watching** (#13) | Billig, atmosfærisk, gir stealth mer dybde | S–M |
| 6 | **Zone Lures** (#15) | Svært STALKER, liten | S–M |
| 7 | **Last Words** (#2) | Hvert lik blir en historie | M |
| 8 | **Echoes** (#4) | Minst av alle, rask gevinst | S–M |

Raske gevinster (S til S–M): **Echoes**, **Know Your Rifle**, **Zone Lures**, **Knocked-off Headgear**,
**Weather-masked hearing**, og **Lost GPS** hvis det tekniske holder.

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
I tillegg ligger *Blood pool with trails and steps* (xcvb) i GAMMA-listen, men er **avslått**.
Den gir blodpøler, blodspor og blodige fotspor. Selve sporene finnes altså. Det nye er flukten,
sporingen og koblingen til jakt. Må finne ut *hvorfor* GAMMA slo av begge (ytelse? krasj?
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

## Del 2: Funksjoner fra andre svært immersive spill

*Lagt til samme dag.* Undersøkte rundt 35 spill og modmiljøer i fire grupper:

- **Overlevelse:** The Long Dark, DayZ, Project Zomboid, Green Hell, Cataclysm: DDA, UnReal World,
  SCUM, Kenshi, The Forest / Sons of the Forest, Rain World
- **Atmosfæriske FPS-er / immersive sims:** Metro-serien, Far Cry 2, Alien: Isolation, Dead Space,
  Thief, Prey (2017), Deus Ex, Pathologic 2, Hunt: Showdown, Half-Life: Alyx, STALKER 2,
  Kingdom Come: Deliverance 1–2, Red Dead Redemption 2, Death Stranding
- **Taktisk / milsim:** Escape from Tarkov, Arma 3 (ACE3, ACRE2), Arma Reforger, Ground Branch,
  Ready or Not, Gray Zone Warfare, Squad, Insurgency: Sandstorm
- **Immersion-mods i andre spill:** Skyrim, Fallout NV/4, RDR2, Cyberpunk 2077, Kenshi,
  Mount & Blade / Bannerlord, Arma 3, DayZ

**Filter:** funksjonen må mangle i GAMMA eller kunne forbedres kraftig, kunne lages med script, og
passe i Sonen. Hver kandidat er søkt etter som eksisterende Anomaly-addon. Reddit, ModDB, Steam og
fan-wikier var stort sett blokkert herfra, så beskrivelsene av spillene bygger på søkeutdrag.

### Oversikt: nye kandidater (#11–#28)

| # | Navn | Inspirert av | Kort | Finnes for Anomaly? | Str. |
|---|---|---|---|---|---|
| 11 | **Under Fire** ⭐ | Squad, Arma (ACE/TPW), Insurgency, Ground Branch | Nedholdingsild: kuler som passerer nær gir vignett, våpensving, pust og panikkreplikker | *Under Fire v0.1*, ikke i GAMMA, tidlig versjon → kraftig forbedring | M |
| 12 | **Witnesses & Faces** ⭐ | KCD 1–2, RDR2, Deus Ex, Thief | Drap koster bare goodwill hvis noen så det eller liket blir funnet. Maske skjuler ansiktet | Ingen funnet | M |
| 13 | **The Zone Is Watching** ⭐ | Hunt: Showdown, Alien: Isolation, Half-Life: Alyx | Kråker, hunder, detektorpip og hoste avslører deg for AI | Ingen funnet | S–M |
| 14 | **Morale & Rout** | Ready or Not, Ground Branch, Immersive Citizens, ACE | Squads med lav moral trekker seg tilbake, overgir seg eller later som | Delvis (Mugging System, Intimidate, AlifePlus på fraksjonsnivå) | M–L |
| 15 | **Zone Lures** ⭐ | STALKER 2 (Bayun) | Falske rop om hjelp nær kontrollere og psy-felt. Noen ganger ekte | Ingen funnet | S–M |
| 16 | **Spoor & Signs** | UnReal World, The Long Dark | Tekstavlesning av ekte spor der squads og mutanter faktisk har gått | Ingen funnet | M |
| 17 | **Grudges** | RDR2 *enRAGE*, Shadow of Mordor | Navngitte fiender som husker deg og jakter deg. Kan kjøpes fri | Delvis (Bounty Squads er ansiktsløse) | M–L |
| 18 | **Grime, Blood & Smell** | KCD 1–2, RDR2, Morrowind/Oblivion-mods | Skitt, blod og lukt: NPC-kommentarer og priser, mutanter lukter deg | Delvis (*Anomaly UNLOCKED*, uklart) | M |
| 19 | **Ringing Ears** | ACE3 Hearing, Tarkov-headset | Hørselsskade fra eksplosjoner og skyting innendørs. Hjelm og maske demper | Ingen (GAMMA har bare tinnitus-lyd) | S–M |
| 20 | **Know Your Rifle** | Escape from Tarkov | Feiltypen er skjult til du inspiserer våpenet. Ulik tid å rette | Forbedrer GAMMAs WPO-jamming | S |
| 21 | **Lost GPS** | Far Cry 2, Thief, Arma Reforger, The Long Dark | Egen posisjon forsvinner fra PDA-kartet under jorda, i psy-felt og under emisjoner | Ingen funnet. **Teknisk uavklart** | S |
| 22 | **Checkpoints & Contraband** | Kenshi | Militæret og Duty visiterer deg, beslaglegger eller tar bestikkelse | Ingen funnet | M |
| 23 | **Bad Footing** | The Long Dark, Death Stranding, ACE Fatigue, Tarkov | Overlastet sprint i nedoverbakke gir snubling og forstuing. Utstyret rasler | Ingen funnet | S–M |
| 24 | **Knocked-off Headgear** | RDR2 | Kraftig treff eller eksplosjon kan slå av hjelm eller gassmaske | Ingen funnet | S |
| 25 | **Wounds That Fester** | Green Hell, Gray Zone Warfare, DayZ | Ubehandlede sår blir infeksjon og feber. Indre skader gir hoste | Delvis (*Anomaly UNLOCKED*: infeksjon fra slakting) | M |
| 26 | **Road Encounters** | Skyrim *Immersive World Encounters*, RDR2 *Bandit Hideouts* | Iscenesatte scener: bompengeposter, lokkeduer, konvoier | Delvis (Bounty/Mugging Squads) | L |
| 27 | **Enlist** | M&B *Freelancer*, Bannerlord *Enlisted* | Verv deg i en ekte squad. Ordre fra squadens mål, lønn ved oppstilling | Delvis (Warfare-leie, *Zone Operations*-kontrakter) | L |
| 28 | **Zone Superstitions** | UnReal World (ånder) | Ofringer ved døde stalkeres plasser. Sonen «merker» grådighet | Ingen funnet | S–M |

### De sterkeste kandidatene i detalj

#### 11. Under Fire – nedholdingsild · M ⭐

**Fra:** Squad (effekt etter kaliber, vignett i stedet for full uskarphet, sving), Arma ACE/TPW EBS,
Insurgency: Sandstorm (stemmen endres under kraftig ild).

**I Sonen:** Kuler som smeller forbi deg gjør at synet snevres inn, våpenet svinger mer og pusten
blir tung. Karakteren roper korte panikkreplikker. Kraftigere kaliber gir sterkere effekt.
Erfaring (GAMMA Skill System) gjør at du roer deg fortere.

**Hvordan:** `bullet_on_update` (modded exes) → minste avstand fra fiendtlige kuler til spillerens
hode. Suppresjonen bygges opp etter kaliber og trappes raskt ned. Effekter via eksisterende
PPE- og kamera-effektorer og våpensving. Replikker fra Voiced Actor. MCM for styrke.

**Finnes?** *Under Fire v0.1* (ModDB, ikke i GAMMA) har kamerarykk og sløret syn. Ingen
kaliberskalering eller GAMMA-integrasjon funnet. Dette blir en kraftig forbedring, ikke en kopi.

**Risiko:** Mange kuler på en gang gir ytelseskostnad, så sporingen må throttles og avgrenses.
Kan bli irriterende, så standardverdiene bør være forsiktige.

#### 12. Witnesses & Faces – vitner og ansikter · M ⭐

**Fra:** KCD 1–2 (vitner flykter eller melder fra), RDR2 (maske gjør det vanskeligere å kjenne deg
igjen), Deus Ex (NPC-er husker konkrete handlinger), Thief (vakter reagerer på lik).

**I Sonen:** Dreper du en nøytral eller vennlig stalker, koster det bare goodwill hvis noen så det,
eller hvis liket blir funnet og sporet tilbake til deg. Med gassmaske eller balaklava er du
«en ukjent stalker», og skylden kan havne på feil fraksjon. Et vitne som flykter, kan du stoppe.
Ellers melder det fra på radio (kobles til #3). Funnet lik setter NPC-er i alarm, og de leter.

**Hvordan:** Hook goodwill-straffen ved drap (`npc_on_death_callback` + relasjonslogikken) og sjekk
hvem i nærheten som så spilleren i drapsøyeblikket. Motoren regner allerede ferske lik som fare
(`ai_danger_corpse_mult` i modded exes). Vi legger på konsekvensen. Maske = sjekk hjelmslot.

**Finnes?** Ingen vitnesystem funnet for Anomaly. Bygger videre på GAMMAs *Killing Friends
Reduces Goodwill* og *Stealth Kill Detection Fix*.

**Risiko:** Må koordineres med GAMMA-scripts som endrer goodwill. Uten straff for lik som blir
funnet senere blir det for lett å drepe uten konsekvens.

#### 13. The Zone Is Watching – lydfeller · S–M ⭐

**Fra:** Hunt: Showdown (kråker, hunder og kjettinger røper deg), Alien: Isolation (fienden hører
bevegelsessensoren), Half-Life: Alyx (hosten din vekker den blinde Jeff).

**I Sonen:** Kråker letter skrikende når du kommer for nær, landsbyhunder bjeffer om natta og
tushkanoer piler av gårde. Detektor- og geigerpip kan høres av fiender i nærheten, og du hoster i
kjemiske skyer eller røyk uten maske. Alt dette varsler NPC-er og mutanter i nærheten, så det
lønner seg å bevege seg rolig.

**Hvordan:** Kråker finnes allerede som objekter i Anomaly: nærhetssjekk → de letter, og en lyd
spilles. AI-varsel enten som lyd med AI-lydtype (`sound_object` + `snd_type`) eller som direkte
varsling fra script (`npc_on_danger_location_add` / `make_enemy_visible` i modded exes).
**Må testes** hvilken som fungerer best.

**Finnes?** Ingen funnet. *Audio Expansion* har kråkelyder, men bare som stemning.

**Risiko:** Lav–middels. Må spille sammen med Stealth Overhaul (light gem, AI-hørsel).

#### 14. Morale & Rout – moral og flukt · M–L

**Fra:** Ready or Not (moral avgjør overgivelse, noen later som), Ground Branch 1.0 (moral faller
når allierte dør), Immersive Citizens (*Survival Instinct*), ACE Captives.

**I Sonen:** Squads har moral bygget av rang, tap, skader og nær-treff. Når moralen ryker, trekker
de seg tilbake mot nærmeste base, kryper unna eller overgir seg. Banditter kan late som. Monolith
og militæret bryter nesten aldri.

**Hvordan:** `npc_on_member_death_reaction`, `npc_on_critically_wounded`,
`npc_on_danger_location_add` → moral per squad. Retrett via squad-målet, overgivelse via den
eksisterende vanilla-tilstanden.

**Finnes?** Delvis: *Mugging System*, *Intimidate*, *NPCs Surrender Chance*, *AlifePlus*
(fraksjonsnivå, avslått i GAMMA). Ingen moral med retrett på squad-nivå.

**Risiko:** Høy. Må integreres med GAMMA AI Rework (`tactical_behavior.script`). Bør vente til
AI Rework er gjennomgått grundig.

#### 15. Zone Lures – Sonen lokker · S–M ⭐

**Fra:** STALKER 2 (Bayun, en mutant som etterligner stalkeres rop om hjelp).

**I Sonen:** Nær kontrollere, i psy-felt og om natta hører du «Hjelp… noen…» fra én retning. Det
er eksisterende replikker fra sårede NPC-er. Følger du lyden, finner du et bakhold, ingenting,
eller noen ganger en ekte såret stalker. Senere kan falske nødrop også dukke opp på radioen (#3).

**Hvordan:** Eksisterende stemmelinjer spilles posisjonert. Utfallet trekkes etter sted og
psy-tilstand.

**Finnes?** Ingen funnet.

**Risiko:** Lav. Må være sjelden for å beholde effekten.

#### 16. Spoor & Signs – les sporene · M

**Fra:** UnReal World (loggen sier hvor ferske sporene er og hvilken vei de går), The Long Dark.

**I Sonen:** Krysser du stedet der en mutantflokk eller squad faktisk har gått, får du en kort
observasjon: *«Ferske pseudohundspor, 3–4 dyr, mot gården. Kanskje en time gamle.»* Jaktutstyr og
Skill System gjør avlesningen mer presis.

**Hvordan:** Logg squad-posisjoner med lav frekvens (samme A-life-lag som #3 og #4) og sjekk når
spilleren er i nærheten. Diskrete tekstmeldinger. Passer sammen med blodspor (#5).

**Finnes?** Ingen funnet.

**Risiko:** Lav, så lenge meldingene er vage og sjeldne (ikke en radar).

#### 17. Grudges – navngitte fiender · M–L

**Fra:** RDR2-moden *enRAGE* (et nemesis-system), Shadow of Mordor.

**I Sonen:** En stalker som slapp unna, eller vennen til en du drepte, får navn og blir din fiende.
Han sender PDA-trusler, leder en jegersquad og legger seg i bakhold ved stashen din (som *Being
Watched* fra The Forest). Du kan gjøre opp via en mellommann eller trader.

**Hvordan:** Deler NPC-hukommelse med #6 Acquaintances. Jakten gjenbruker logikken fra Bounty Squads.

**Finnes?** Delvis: GAMMA Bounty Squads (ansiktsløse) og AlifePlus hevnsquads (avslått). Ingen
personlige nemesiser.

**Risiko:** Middels.

#### 20. Know Your Rifle – les feilen selv · S

**Fra:** Escape from Tarkov (du inspiserer våpenet for å finne ut hva slags feil det er).

**I Sonen:** Når våpenet svikter, vet du ikke hvorfor før du inspiserer det med den eksisterende
animasjonen. Klikk, feilmating og dobbeltmating tar ulik tid å rette.

**Hvordan:** WPO-scriptet `arti_jamming.script` har allerede typene (misfire, jam, superjam).
Skjul meldingen, vis den ved inspeksjon, og juster tiden.

**Finnes?** Forbedrer GAMMAs eksisterende jamming. Ingen slik mod funnet.

**Risiko:** Lav, men flere GAMMA-mods overstyrer `arti_jamming.script` (f.eks. *Unjam Reload on
the same key*), så det må patches forsiktig.

### Kort om resten

- **#18 Grime, Blood & Smell:** skjulte tellere for skitt, blod og lukt. Traders og ledere
  kommenterer og pruter, og mutanter lukter deg lenger unna. Vask i elver, i regn eller i hideout.
  Kan få med «You look like hell»: NPC-er kommenterer stråling, blødning, feil fraksjonsdrakt og fyll.
- **#19 Ringing Ears:** kan bygges sammen med #11. Eksplosjoner og skyting innendørs gir midlertidig
  nedsatt hørsel. Hjelm og gassmaske demper lyd, men beskytter. Lyddemper skåner ørene.
- **#21 Lost GPS:** krever at spillerens egen kartmarkør kan skjules via script eller DXML. Det er
  **ikke verifisert**. Hvis det går, er det en liten og effektfull mod.
- **#22 Checkpoints & Contraband:** passer lore (bestikkelser ved militærsjekkpunktet på Cordon).
  Fyller et hull som del 1 fant.
- **#23 Bad Footing:** kobles til Body Health System (skade på ben) og vekt. Må være mildt.
- **#24 Knocked-off Headgear:** `drop_item` på hjelmslot ved kraftig hodetreff. Liten, men
  dramatisk. Lav sjanse.
- **#25 Wounds That Fester:** overlapper GAMMAs nøye balanserte medisinsystem. Lav prioritet.
- **#26 Road Encounters** og **#27 Enlist:** store prosjekter. Vurderes etter at fundamentene fra
  del 1 finnes.
- **#28 Zone Superstitions:** lore-rikt, men lett å gjøre «gamey». Wildcard.

### Fra andre spill, men finnes allerede eller krever assets

| Funksjon (spill) | Hvorfor droppet |
|---|---|
| Gassmaskefilter med klokke (Metro) | *Drunk's Enhanced Toxic Air* finnes (ikke i GAMMA) |
| Tørke visiret, regndråper (Metro, ACE) | Tørking finnes i Anomaly/GAMMA. *IRDVD* gir regndråper |
| Magasinsjekk (Tarkov) | *Ammo Check* ligger i GAMMA (avslått) |
| Kart i hånda (Far Cry 2) | GAMMA 3D PDA |
| Lagringsregler (Alien: Isolation, KCD) | YACS, *Ironman Roguelite* (avslått i GAMMA) |
| Overoppheting (ACE) | WPO har det. GAMMA slår det av med vilje |
| Inne/ute-akustikk (Arma Reforger) | EFX i modded exes + *Spatial Audio Rework* (avslått i GAMMA) |
| Baser som skifter eier (Kenshi) | Warfare |
| Leie soldater | *Warfare Base Support* |
| Behov, jakt, minimal HUD, klatring (Skyrim/FNV-mods, Arma) | Finnes i GAMMA |
| Kosthold og vitaminer (Green Hell, SCUM) | Kolliderer med xcvbs Hunger/Thirst/Sleep |
| Lik som råtner (RDR2), mimics (Prey), effigier (The Forest), snø og sesonger | Krever 3D-assets eller teksturer |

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
- Del 2, eksisterende Anomaly-addons: [Under Fire v0.1](https://www.moddb.com/addons/under-fire-v01) ·
  [Intimidate](https://www.moddb.com/addons/anomaly-151-intimidate-enemies-into-surrendering-mcm-v1-0) ·
  [Anomaly UNLOCKED](https://www.moddb.com/addons/anomaly-unlocked1) ·
  [Audio Expansion](https://www.moddb.com/addons/audio-expansion) ·
  [Warfare Base Support](https://www.moddb.com/addons/warfare-base-support) ·
  [Zone Operations](https://www.moddb.com/addons/zone-operations-mixon) ·
  [Drunk's Enhanced Toxic Air](https://www.moddb.com/addons/drunks-enhanced-toxic-air-152) ·
  [IRDVD](https://www.moddb.com/addons/irdvd-dynamic-visor-drops) ·
  [Blood Pools (xcvb)](https://www.moddb.com/mods/stalker-anomaly/addons/blood-pools-with-trails-and-steps)
- Del 2, spill: [Squad suppression](https://www.joinsquad.com/archive/squad-update-6-0-release-notes-eb2b4) ·
  [ACE3 Hearing](https://ace3.acemod.org/wiki/feature/hearing) ·
  [ACE3 Captives](https://ace3.acemod.org/wiki/feature/captives) ·
  [ACE3 Advanced Fatigue](https://ace3.acemod.org/wiki/feature/advanced-fatigue) ·
  [Tarkov malfunctions](https://escapefromtarkov.fandom.com/wiki/Weapon_malfunctions) ·
  [Insurgency: Sandstorm immersion](https://news.xbox.com/en-us/2021/09/13/creating-immersion-and-intensity-in-insurgency-sandstorm/) ·
  [Hunt: Showdown noise](https://www.pcgamer.com/noise-might-be-your-greatest-foe-in-hunt-showdown) ·
  [Alien: Isolation tips](https://kotaku.com/tips-for-playing-alien-isolation-1643391269) ·
  [Half-Life: Alyx – Jeff](https://combineoverwiki.net/wiki/Jeff) ·
  [STALKER 2 AI/Bayun](https://store.epicgames.com/news/stalker-2-heart-of-chernobyl-new-details-on-open-world-gameplay-and-enemy-ai-revealed) ·
  [KCD2 crime](https://kingdomcomedeliverance.wiki.fextralife.com/Crime+System) ·
  [KCD2 body odour](https://pcgamer.com/games/rpg/ugh-kingdom-come-deliverance-2-has-a-body-odour-broadcasting-system-where-your-stink-can-alert-nearby-npcs) ·
  [RDR2 hat falls off](https://www.gamespot.com/articles/your-hat-can-fall-off-in-red-dead-redemption-2-and/1100-6461904/) ·
  [RDR2 enRAGE](https://www.gamesradar.com/games/red-dead/red-dead-redemption-2-gets-a-shadow-of-mordor-style-nemesis-system-in-massive-new-mod-where-everyone-you-cross-in-the-west-can-become-your-nemesis/) ·
  [Death Stranding balance](https://www.powerpyx.com/death-stranding-how-to-balance-cargo) ·
  [The Long Dark sprains](https://thelongdark.fandom.com/wiki/Sprained_ankle) ·
  [UnReal World tracks](https://steamcommunity.com/app/351700/discussions/0/3939020962918603525) ·
  [Green Hell body inspection](https://gamepressure.com/green-hell/body-inspection/zec830) ·
  [Kenshi contraband](https://www.nexusmods.com/kenshi/articles/48) ·
  [Immersive Citizens](https://www.nexusmods.com/skyrimspecialedition/mods/173) ·
  [Immersive World Encounters](https://www.gamepressure.com/newsroom/final-version-of-skyrim-mod-immersive-world-encounters-goes-live/zd33fa) ·
  [M&B Freelancer](https://www.moddb.com/mods/mount-blade-warband-freelancer-mod/features/freelancer-features) ·
  [KCD player marker mod](https://www.nexusmods.com/kingdomcomedeliverance/mods/389)
- Spillerklager: [«Is everything supposed to be that empty»](https://www.moddb.com/mods/stalker-anomaly/forum/thread/is-everything-supposed-to-be-that-empty) ·
  [Ultimate Dialogue Expanded](https://www.moddb.com/mods/stalker-anomaly/addons/ultimate-dialogue-expanded) ·
  [STALKER 2 «lack of recognition»](https://steamcommunity.com/app/1643320/discussions/0/4626980894528298930) ·
  [Milspec PDA](https://www.moddb.com/addons/milspec-pda-for-anomaly-151-152-and-gamma) ·
  [STALKER 2 kuttede PDA-funksjoner](https://www.videogamer.com/news/stalker-2-npcs-hide-cut-features-players-been-begging-for) ·
  [«GAMMA for mye Tarkov»](https://steamcommunity.com/app/1643320/discussions/0/4626980689722561553)
