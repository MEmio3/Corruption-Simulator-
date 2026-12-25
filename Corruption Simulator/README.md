# Corruption Simulator

Double-click **Open in Godot** on this PC, or import [project.godot](project.godot) in Godot 4.7.2. Press **F5** for the animated opening and sign-in screens.

For accounts, run `python Backend/Service/local.py` from this folder if the local service is offline. [Sign-in setup](Docs/Opening.md) covers dependencies and the MySQL location.

| Folder | Contents |
|---|---|
| Game | [Start.tscn](Game/Start.tscn), scripts, character art, fonts and effects |
| Backend | Authentication service, [account schema](Backend/Database/Accounts.sql) and private local data |
| Docs | [Animation preview](Docs/Previews/Opening.mp4), [CSC 370 diagrams](Docs/Database/Diagrams.pdf), [normalization notes](Docs/Database/Normalization.md), design plans and original references |
| Archive | Prior builds, drafts and retired local data on the development PC |

Share the opening ZIP in Docs/Previews. Keep the local database folders and Archive private. Godot regenerates its .godot cache automatically.
