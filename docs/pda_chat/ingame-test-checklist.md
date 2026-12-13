# Modern PDA Chat – sjekkliste i spillet

Første test i et kjørende spill. Rundt 10 minutter.

## 1. Oppstart
- [ ] Spillet starter uten krasj. Hvis `[font]`-linjer står i loggen, viser de hvilken
      `bpc_font_h…` som ble valgt for skjermhøyden din (f.eks. `h=1440 … bpc_font_h1440`).
- [ ] MCM har siden **Modern PDA Chat** med alle valg og tekster.

## 2. Meldinger på HUD-en
- [ ] Vent på en melding (eller snakk med en handelsmann). Teksten er i den nye fonten:
      smal, skarp og ikke uskarp eller pikselert.
- [ ] Avsenderen står til venstre i ravfarge, klokkeslettet til høyre i grått og teksten under.
- [ ] Et mørkt, gjennomsiktig panel med en tynn farget stripe ligger **bak** teksten, ikke over.
- [ ] Panel, bilde og tekst tones ut samtidig.
- [ ] Lange meldinger brytes pent innenfor panelet, og meldingene ligger ikke oppå hverandre.

## 3. MCM
- [ ] Bytt aksentfarge, panel (av/lys/mørk), bilder (normal/liten/av) og «Show the time».
      Neste melding følger valgene.
- [ ] «Column width»: bytt, last inn en save, og se at kolonnen endrer bredde.
- [ ] «Modern font» av: neste melding er i spillets vanlige font.
- [ ] «New look» av: neste melding ser ut som før.

## 4. PDA-loggen
- [ ] Åpne meldingsloggen i PDA-en. Oppføringene har samme font og farger, og et mindre bilde.

## 5. Andre steder
- [ ] Inventaret: antallet på stablede ting står i den nye fonten og ser greit ut.

## Kjente usikkerheter å se etter
- Teksten er litt for stor eller liten for smaken: si fra, så justeres størrelsen
  (`EM_PER_HEIGHT` i `tools/fontgen/make_font.py`).
- Panelet er for mørkt eller for lyst: prøv «dark» eller «light», eller si fra.
- Mangler panelet helt, er exe-versjonen eldre enn `AttachChildKeepOwner`. Da lages det med
  vilje ikke, så det aldri kan legge seg over teksten. Resten skal virke.
