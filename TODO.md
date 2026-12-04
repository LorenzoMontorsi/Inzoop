# TODO per Claude (sessione sull'altro PC)

Stai continuando un lavoro iniziato su un altro PC. Leggi tutto questo file, poi
[README.md](README.md) e [docs/NOTES.md](docs/NOTES.md), prima di fare qualsiasi cosa.

## Obiettivo

Co-op tra amici per **inZOI** (Steam, appid 2456740, copia originale), seguendo il playbook
<https://github.com/cranebeaker/coop-anything> (leggi il suo `AGENTS.md` e
`playbook/networking-steam-spacewar.md`).

L'utente ha scelto come primo traguardo l'**MVP "pupazzi"**: lobby Steam più launcher; ognuno gioca
la propria casa e vede gli Zoi degli amici come pupazzi che si muovono nella propria città.
Le fasi successive (chat e ora del giorno condivise, poi mondo condiviso con host autoritativo)
vengono dopo.

## Preferenze dell'utente (decise da lui)

- Parla **italiano** e vuole risposte concrete e brevi.
- Puoi installare gli strumenti necessari senza chiedere ogni volta. Chiedi solo per cose grosse.
- Si lavora sull'**installazione originale** del gioco, con modifiche solo aggiuntive e removibili
  (`dwmapi.dll` + cartella `ue4ss` in `BlueClient\Binaries\Win64`). Niente copia del gioco da 40 GB.
  Prima di ogni test bisogna avere il backup dei salvataggi (`install.ps1` lo fa da solo).
- Il repository GitHub è **pubblico**: niente file del gioco, dump, salvataggi o percorsi personali.
- Commit con la riga `Co-Authored-By` di Claude; fai push solo quando lo chiede l'utente.

## Fatti già verificati (PC 1, 2026-12-04)

- UE 5.6.1 Shipping, nessun anti-cheat. UE4SS v4.0.0 si aggancia senza configurazioni personalizzate.
- Il `steam_api64.dll` del gioco (Steamworks 1.64) ha tutta la flat API per lobby e P2P, quindi si usa
  l'appid del gioco e non Spacewar.
- Zoi = `BP_B1Character_C`; lo Zoi selezionato si ottiene con `B1PlayerController:GetB1Character()`.
  `PC.Pawn` è nil.
- `B2CheatManager` ha `B2ExportCharacterAttribute(Filename, EntityId)`,
  `B2Character_CreateFromJsonFile(Filename)`, `B2DespawnCharacter(EntityId)`, `B1Teleport(...)`.
  **Non ancora provati.**
- Il Lua di UE4SS **non** esporta l'API C di Lua, quindi niente moduli C (per esempio socket) dentro la mod Lua.
- Messaggi innocui: `LogCFCore: Couldn't load mods library from disk` (CurseForge), `nvigi ... min spec`.
- inZOI vuole almeno **10 GB liberi su C:**. Al primo avvio dopo un aggiornamento la schermata
  `PsoLevel` (compilazione shader) può durare vari minuti: non è un blocco.
- Steam a volte richiede di nuovo l'EULA: il lancio resta fermo in silenzio, vedi
  `Steam\logs\console_log.txt` (`waiting for user response to ShowEula`).

## Trappole già incontrate

- **F8 / DumpJMAP:** ogni pressione rifà il dump (circa 180 MB) sovrascrivendo il file. Prima di
  leggerlo aspetta che dimensione e data restino ferme. Il tasto è stato tolto dalla mod v2; se lo
  rimetti, proteggilo da ripetizioni.
- `LoopAsync` durante il caricamento accumula chiamate che poi partono tutte insieme: è normale.
- Il test del clone aggiunge uno Zoi vero al mondo: **dì all'utente di uscire senza salvare**.

## Da fare, in ordine

1. [ ] **Installazione su questo PC:** `powershell -ExecutionPolicy Bypass -File .\install.ps1`
       (trova inZOI da solo; altrimenti usa `-GameDir`). Controlla che `UE4SS.log` mostri
       `[InZoiCoopProbe] v2 loaded`.
2. [ ] **Esperimento del clone** (mod `InZoiCoopProbe`, in città): Ctrl+F5 export → Ctrl+F6 clone →
       Ctrl+F7 follow per circa 20 s → Ctrl+F7. Leggi le righe `[InZoiCoopProbe]` in `UE4SS.log`.
       Domande a cui rispondere:
       - dove scrive il file `B2ExportCharacterAttribute`? Cerca file nuovi in `Documenti\inZOI`,
         `%LOCALAPPDATA%` e nella cartella del gioco. Com'è fatto il JSON e quanto pesa?
       - `B2Character_CreateFromJsonFile` crea davvero un `B1Character`? Con quale `EntityId`?
       - il clone spostato con `K2_SetActorLocation` resta dov'è o la simulazione lo riporta indietro?
         Si anima (camminata) o scivola?
       - se la chiamata del cheat manager non fa nulla, prova `B2Character_ExtractAttributeToJson`,
         oppure i comandi da console (`ConsoleEnablerMod`, tasto `~`).
3. [ ] **Rendere il clone un pupazzo:** togliere AI e comportamenti (controller, brain/ECS), tenerlo
       fuori dai salvataggi oppure fare `B2DespawnCharacter` prima di ogni salvataggio (hook su
       SaveGame), e trovare come pilotare le animazioni (velocità e locomozione, oppure
       `UAnimSingleNodeInstance`; vedi `playbook/engine-families.md`, sezione UE4/5).
4. [ ] **Trasporto e launcher:** il Lua non ha socket. Opzione consigliata: un launcher esterno
       (`InZoiCoop.exe`, C# o C++) che inizializza Steam con l'appid 2456740 usando il
       `steam_api64.dll` del gioco (`Engine\Binaries\ThirdParty\Steamworks\Steamv164\Win64`), crea e
       entra nelle lobby, invita gli amici, inoltra i pacchetti via `ISteamNetworkingMessages` e
       scambia lo stato con la mod tramite file di bridge (circa 10 Hz). Alternativa: una mod C++
       per UE4SS, che però richiede il repository privato UEPseudo (account Epic collegato a GitHub:
       va chiesto all'utente). Segui le regole del playbook: accettare la sessione con polling,
       keep-alive, retry finché Steam non è pronto, offset di `SteamNetworkingMessage_t` su x64.
5. [ ] **Protocollo MVP:** ogni 100 ms posizione, rotazione e velocità dello Zoi selezionato; JSON
       dell'aspetto all'ingresso nella lobby; i pupazzi compaiono e scompaiono a ogni join e leave.
6. [ ] **Test** con due istanze o due account (playbook `multi-instance-testing.md`), poi la QA onesta.
7. [ ] Aggiornare `docs/NOTES.md` e questo file man mano. Alla fine, se l'utente è d'accordo, fare
       una PR al playbook coop-anything (`games/inzoi/`).

## Struttura del repository

```
install.ps1                         installer / -Uninstall (UE4SS v4.0.0 con SHA-256)
mod/InZoiCoopProbe/Scripts/main.lua mod sonda (export/clone/follow)
tools/jmap_index.py                 indice delle classi da un dump .jmap (python -I jmap_index.py dump.jmap idx.pkl)
docs/NOTES.md                       note di reverse engineering
```
