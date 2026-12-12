# Zone Memory – sjekkliste for første test i spillet

Alt er testet utenfor spillet: LuaJIT med en mock-motor, og den ekte DXML-parseren mot
GAMMAs hovedmeny. Dette er det som må bekreftes i en ekte GAMMA-installasjon. Gå gjennom
listen i rekkefølge. Ser du en linje som starter med `!BZM` i loggen
(`appdata/logs/xray_<navn>.log`), er det en fanget feil. Spillet skal fortsette,
men send meg linjen.

## 1. Installasjon og hovedmeny (2 min)
- [ ] Bygg zip med `tools/package_zone_memory.sh` (eller zip `mods/zone_memory/gamedata`)
      og installer i MO2 nederst.
- [ ] Start spillet. Hovedmenyen viser **Past Runs** over «Quit».
- [ ] Klikk **Past Runs**: skjermen åpner med «No runs yet». **Close** og ESC tar deg tilbake.
- [ ] Ingen `!BZM` i loggen.

## 2. Ny ironman-run (10 min)
- [ ] Ny game, ironman. Gå litt rundt, drep noe, plukk opp et artefakt, kjøp og selg hos en trader.
- [ ] Sett hurtigtast i MCM → Zone Memory → *Journal hotkey*. Trykk den: vinduet åpner.
- [ ] Fanen **Today so far** viser en forhåndsvisning med dagens hendelser.
- [ ] **Nerd stats** viser fraksjon, våpen (skudd, treff %), sted og tid.
- [ ] Skriv et notat og trykk **Write in journal**. Det dukker opp i Journal.
- [ ] PDA: finnes en **Journal**-fane? (Det krever nyere modded exes; mangler den, holder hurtigtasten.)

## 3. Dagskifte (5 min)
- [ ] Sov over midnatt (eller vent). Du får en PDA-melding om at dagen er skrevet i dagboka.
- [ ] Journal viser oppføringen for dag 1, og teksten nevner ting som faktisk skjedde.

## 4. Lagring og arkiv (3 min)
- [ ] Lagre. I `appdata` (med MO2: *overwrite*) finnes `zone_memory_index.bzm` og
      `zone_memory_run_<id>.bzm`.
- [ ] ESC → Past Runs: runen vises som «o Navn (Day N)» og alle fanene har innhold.
- [ ] Bytt bane og tilbake. **Places** viser begge banene med tid.

## 5. Død i ironman (det viktigste)
- [ ] Dø (en anomali er raskest). Death-menyen har **Past Runs**.
- [ ] Runen står som falt («+ Navn»). Story viser nekrolog, «Killed by …», sted, tid og vær,
      og Journal har en siste, uferdig oppføring.
- [ ] Skriv en gravskrift og trykk **Save epitaph**, og deretter **Export text**. Det kommer en `.txt` i `appdata`.
- [ ] Graveyard viser dødsårsaken.

## 6. Rykter (5 min)
- [ ] Ny karakter som starter (eller går til) banen der forrige døde. Etter rundt 45 sekunder
      kommer en «Stalker gossip»-melding med navnet.

## 7. Vanlig run (ikke ironman)
- [ ] Dø og last inn en save. Runen er fortsatt «o», og Story viser «Lives lost: 1».
- [ ] **Retire character** spør om bekreftelse, og runen blir arkivert som «- Navn».

## 8. Run-timer (0.3.0, 5 min)
- [ ] Klokka står øverst til høyre på HUD-en (`0:01:23`) og tikker jevnt hvert sekund.
- [ ] Den forsvinner når du åpner inventar, PDA eller en dialog, eller sikter med kikkertsikte, og kommer tilbake etterpå.
- [ ] Trykk ESC og vent et halvt minutt. Klokka har ikke tellet den tiden.
- [ ] Sov noen timer. Klokka har bare tellet de få sekundene søvnen tok.
- [ ] Sett en hurtigtast i MCM (Run timer → Hide or show the timer). Tasten skjuler og viser
      klokka, og valget står fortsatt etter et banebytte.
- [ ] Prøv hjørne, størrelse, farge og «Show seconds» i MCM. Klokka følger med med én gang.
- [ ] Slå på to-tre av linjene under klokka (Day, This session, Money). De står under klokka.
- [ ] Bytt bane, lagre, og last inn. Past Runs → Progress → Run time viser Sessions 2.
      Saves teller lagringene dine pluss autosaves (ny run og søvn lager hver sin), men ikke
      selve banebyttet. Splits viser tiden for «First time in …».
- [ ] Bytt bane, gå noen minutter, og last inn autosaven fra banebyttet. Sessions går opp
      med én.

## Kjente usikkerheter å se etter
- Knappen i hovedmenyen ligger nederst eller er klemt. Høyden justeres automatisk når
  menyen er full.
- Tekst som er kuttet eller overlapper i tabellene. Kolonnebredder kan justeres i `bzm_views.script`.
- Bred layout på 16:9-skjerm. Det finnes én layout for begge formater.
- Ytelse: ingen merkbare hakk. Det tunge arbeidet skjer hvert sekund eller hvert femte sekund.
- Run-timeren: skriften (Letterica) kan se annerledes ut enn i mockupen. Om klokka kolliderer
  med noe på HUD-en i G.A.M.M.A., bytt hjørne eller bruk «Nudge» i MCM.
