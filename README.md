# Inzoop: co-op tra amici per inZOI (sperimentale)

Progetto per giocare a **inZOI** in co-op tra amici via Steam, costruito seguendo il playbook
[cranebeaker/coop-anything](https://github.com/cranebeaker/coop-anything).

> **Stato: fase di ricerca.** Non c'è ancora il co-op giocabile. Al momento la mod è una
> "sonda" che verifica se si può creare e muovere un clone di uno Zoi, il primo passo per
> vedere gli Zoi degli amici come pupazzi nella propria città.

Serve una copia di inZOI originale su Steam per ogni giocatore. Il repository non contiene file del gioco.

## Installazione

1. Chiudi inZOI.
2. Scarica questo repository (Code → Download ZIP, oppure `git clone`).
3. Nella cartella del repository apri PowerShell e lancia:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1
   ```
   Lo script:
   - trova inZOI nelle librerie Steam (oppure passa `-GameDir "<cartella inZOI>"`);
   - fa un backup dei salvataggi (`Documenti\inZOI`) nella cartella `backup\`;
   - scarica UE4SS v4.0.0 dal GitHub ufficiale e ne controlla l'hash SHA-256;
   - installa UE4SS (`dwmapi.dll` + cartella `ue4ss` in `BlueClient\Binaries\Win64`) e la mod.
4. Avvia inZOI da Steam. Si apre anche una console nera di UE4SS: è normale.

**Disinstallazione:** `powershell -ExecutionPolicy Bypass -File .\install.ps1 -Uninstall`

## Test attuale (clone dello Zoi)

> ⚠️ Dopo il test **esci senza salvare**, altrimenti il clone finisce nel salvataggio.

In città, con il tuo Zoi selezionato, premi ogni combinazione una volta sola:

| Tasti | Cosa fa |
|---|---|
| Ctrl+F5 | esporta lo Zoi selezionato in JSON (`B2ExportCharacterAttribute`) |
| Ctrl+F6 | crea un clone da quel JSON (`B2Character_CreateFromJsonFile`) |
| Ctrl+F7 | attiva/disattiva il "segui": il clone resta a 2 m da te |
| Ctrl+R | ricarica le mod di UE4SS |

Il risultato è in `BlueClient\Binaries\Win64\ue4ss\UE4SS.log` (righe `[InZoiCoopProbe]`).

## Messaggi noti e innocui

- `LogCFCore: Warning: Couldn't load mods library from disk`: viene da CurseForge, il sistema di mod
  ufficiale di inZOI. Credo non dipenda da UE4SS.
- `nvigi ... failed min spec check`: plugin NVIDIA per l'AI degli Zoi, compare quando la GPU non è
  NVIDIA compatibile.
- inZOI vuole almeno **10 GB liberi su C:**.

## Piano

1. **MVP pupazzi:** lobby Steam con l'appid di inZOI (`steam_api64.dll` del gioco, Steamworks 1.64).
   Ognuno gioca la propria casa e vede gli Zoi degli amici muoversi nella propria città.
2. Chat, sincronizzazione dell'ora del giorno, interazioni base.
3. Mondo condiviso con l'host autoritativo (NPC, oggetti, costruzione).

Note tecniche: [docs/NOTES.md](docs/NOTES.md).
