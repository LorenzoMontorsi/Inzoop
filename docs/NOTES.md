# inZOI: note di reverse engineering per il co-op

## Identità del gioco (triage, 2026-12-04)

- Store: Steam, appid 2456740. Exe: `BlueClient\Binaries\Win64\inZOI-Win64-Shipping.exe` (324 314 032 byte).
- Motore: Unreal Engine 5.6 (5.6.1, rilevato da UE4SS), build Shipping. Progetto `BlueClient`.
- Anti-cheat: nessuno trovato.
- Steamworks: `Engine\Binaries\ThirdParty\Steamworks\Steamv164\Win64\steam_api64.dll` esporta
  `SteamAPI_InitFlat`, `ManualDispatch_*`, `SteamMatchmaking_v009`,
  `SteamNetworkingMessages_SteamAPI_v002`, `SteamFriends_v018`, `SteamUtils_v010`,
  `InviteUserToLobby` e `ActivateGameOverlayInviteDialog`. Si può quindi usare l'appid del gioco
  invece di Spacewar (480).
- Nell'exe ci sono `OnlineSubsystemSteam`, `IpNetDriver` e ListenServer, ma la logica di gioco è single-player.
- Il gioco include Lua.dll e il supporto mod ufficiale tramite CurseForge (`LogCFCore`).

## UE4SS

- v4.0.0 (`dwmapi.dll` come proxy) funziona senza configurazioni personalizzate. Gli scan AOB passano tutti.
- `DumpJMAP()` produce circa 180 MB: 10 562 classi, 20 577 funzioni.
- Il Lua di UE4SS **non** esporta le API C di Lua, quindi non si possono caricare moduli C nativi.
  Per la rete serve un altro canale (per esempio un processo esterno con un bridge su file,
  oppure una mod C++ per UE4SS).

## Classi chiave

| Cosa | Dove |
|---|---|
| Player controller | `BP_B1PlayerController2_C` → `/Script/BlueClient.B1PlayerController` |
| Zoi selezionato | `B1PlayerController:GetB1Character()` / `GetB1Player()`; `PC.Pawn` è nil (il controller non possiede lo Zoi) |
| Zoi | `/Game/Characters/BP_B1Character.BP_B1Character_C` → `B1Player` → `B1Character` → `Character` |
| Id entità | `B1Character:GetEntityId()` → `B1EntityId { int64 Value }` |
| Aspetto | `B1Character.AppearanceComponent` (`B1AppearanceComponent`, `AppearanceSetting` = `B1AppearanceSetting`, 6248 byte); `B1Character:ChangeAppearance(B1CharacterAttribute)` |
| Personaggio del CAS | `BP_B1AppearanceCharacter_C` (manichino del creatore di personaggi) |
| Game mode | `BP_B1GameMode_C` |
| Livello di caricamento iniziale | `/Game/Map/PsoLevel` (precompilazione PSO, ha un `DefaultPawn`) |

## Cheat manager `/Script/BlueClientCore.B2CheatManager`

Funzioni utili per il co-op. Le firme vengono dal dump; il comportamento non è ancora verificato:

- `B2ExportCharacterAttribute(Str Filename, int64 EntityID)`
- `B2Character_ExtractAttributeToJson()`
- `B2Character_CreateFromJsonFile(Str Filename)`
- `B2SpawnCharacter(int64 InEntityId)`, `B2DespawnCharacter(int64 InEntityId)`
- `B2SpawnZoi(int Count, float Radius)`
- `B2ImportAppearancePreset(Name PresetId, Name OutfitPresetId, int64 EntityID)`
- `B1Teleport(float X, float Y, float Z, int64 EntityId)`, `B1TeleportToEntity(int64)`

Altro: `B1AppearanceBlueprintLibrary:ApplyPresetToCharacter`;
`FlyinZOI.B4AppearanceComponent:ApplyCanvasCharacter(Str FolderPath, bool bRefreshMesh)`.

## Prossimi esperimenti

1. Export più clone da JSON: dove viene scritto il file? Il clone compare? (mod `InZoiCoopProbe`, Ctrl+F5/F6)
2. Se lo si sposta con `K2_SetActorLocation`, la simulazione lo rimette a posto? Le animazioni restano? (Ctrl+F7)
3. Come togliere l'AI al clone (pupazzo) senza crash, e come tenerlo fuori dai salvataggi.
4. Trasporto: processo launcher con Steam (appid 2456740) ↔ bridge verso la mod Lua.
