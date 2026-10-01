# Stranded

A SwiftUI app built on Apple's **FoundationModels** framework. You play the pilot of a
small spaceship; you cannot operate the ship directly, only by talking to the onboard AI.
The AI has *tools* it calls to run ship commands (e.g. opening an airlock, balancing
reactor power, buying cargo) and it decides what information to relay back to the pilot.
The "game" is about whether the AI is smart and honest enough to keep you alive.

## How a turn works

The core loop is turn-based, advanced by the game clock:

- The pilot types a line; `ContentView` calls `Ship.current.tick()` **before**
  `session.respond(to:)`. So the AI always reacts to the *post-tick* state.
- `Ship.tick()` advances the clock one hour: life support recharges oxygen while
  enabled **and** powered (otherwise oxygen drains), and any in-progress trip counts
  down its ETA and arrives when it hits zero.
- The AI then reasons over the live ship state and calls zero or more tools; tool
  results come back as strings it decides how to paraphrase to the pilot.

Key survival/economy mechanics wired through `Ship`:
- **Power budget** — every powered device reports a `powerDemand`; the reactor's
  `output` is shared across them. When total demand exceeds output, `powerLevel(_:)`
  scales each device below full efficiency (so you cannot run full thrust *and* full
  life support at once). `effectiveThrust` = throttle × that power level.
- **Oxygen** — the pilot survives only while `oxygen > 0` (`Ship.isAlive`).
- **Credits & cargo** — the ship holds `credits`; you can refuel and buy/sell goods
  at a *docked* station (each `Station` has a `fuelPrice` and a `goods` list).
- **Travel takes time** — a trip sets an `eta` (inter-system legs are much longer than
  intra-system hops) and burns fuel based on distance and throttle speed.

## Architecture

- **FoundationModels** does the LLM work: a `LanguageModelSession` runs with a
  `DynamicProfile` that supplies `Instructions` plus a set of `Tool`s. The model
  calls tools, gets string results, and decides what to tell the user.
- **`Ship`** (`Models/ShipModel.swift`) is the single source of truth for ship state:
  an `@Observable nonisolated final class` with a `static var current` singleton. It
  holds one instance of each device model plus `credits`, `isAlive`, and the
  power/tick logic. It is pure state plus simulation glue — commands flow through the
  per-device tools, and `tick()` drives the clock.
- **Device models** (`Models/`) — one file per device. Each is an
  `@Observable nonisolated final class: CustomStringConvertible` holding its own state,
  a `powerDemand` (where relevant), a `description` (the model-facing text), and an
  `apply(command) -> String` backend that a tool calls.
- **One tool per device** (`Tools/`) — a `struct: Tool, @unchecked Sendable` for each
  device, each owning its `@Generable` command enum and a `@Generable Arguments`
  struct, dispatching to `Ship.current.<device>.apply(_:)`.
- **`Assistant`** (an enum with a static `session`, in `App.swift`) holds the shared
  `LanguageModelSession`. **`AssistantProfile`** registers all the tools and injects
  the live `Ship.current.description` into the `Instructions` so the model always
  sees current state, and states the AI's priorities (keep the pilot alive, balance
  power, time trips).

## File inventory

**App root** (`Stranded/`):
- `App.swift` — `@main` SwiftUI app (`WindowGroup { ContentView() }`) and the
  `Assistant` enum holding the shared `LanguageModelSession`.
- `ContentView.swift` — the UI: transcript rendering, input field, the `tick()` call
  per turn, per-tool "card" views showing live state, and `#if DEBUG` helpers
  (raw-entry sheet, instructions/schema disclosure).
- `Swift+.swift` — small helpers: a safe `Array` `safely` subscript and
  `String.indented` (used to indent device descriptions in the profile).

**`Models/`** (one file per device, plus shared data):
- `ShipModel.swift` — `Ship` singleton: device instances, `credits`, `isAlive`,
  `powerDemand`, `powerLevel(_:)`, `effectiveThrust`, `spend`/`earn`, and `tick()`.
- `EnginesModel.swift` — throttle + fuel; `.setThrottle`, `.refuel` (buys fuel at a
  docked station for credits).
- `ReactorModel.swift` — power source; `output` vs `capacity`; `.setOutput`,
  `.shutdown`. `description` reports demand and any power deficit.
- `LifeSupportModel.swift` — `isEnabled` + `oxygen`; `.enable`/`.disable`/`.vent`.
- `CargoModel.swift` — cargo hold (`CargoItem`s) with weight/capacity;
  `.list`/`.buy`/`.sell` against the docked station, spending/earning credits.
- `NavigationModel.swift` — current system/station, travel destination + ETA;
  lookups (galaxy/system/station), `.travel`, and `arrive()` called by the clock.
- `AirlockModel.swift` — a single airlock (id, label, open/closed);
  `AirlockStatus` enum.
- `System.swift` — `System`/`Station` data (name, `fuelPrice`, `goods`) and the static
  `System.map` of systems (Sol, Alpha Centauri).

**`Tools/`** (one file per tool; each also defines its `@Generable` command enum):
- `AirlockTool.swift`, `LifesystemTool.swift`, `NavigationTool.swift`,
  `EnginesTool.swift`, `ReactorTool.swift`, `CargoTool.swift`.

**`Profiles/`**:
- `AssistantProfile.swift` — the `DynamicProfile`: instructions (priorities + live
  `Ship.current.description`) and the list of registered tools.

## Adding a new device

1. Add a model file in `Models/`: an `@Observable nonisolated final class` with
   `apply(_:)`, `description`, and (if powered) a `powerDemand`. Add its instance to
   `Ship`, include it in `Ship.description`, and (if powered) in `Ship.powerDemand`.
2. Add a tool in `Tools/` conforming to `Tool` with a `@Generable` `Arguments`
   struct (mark it `@unchecked Sendable`) and its command enum defined in the same file.
3. **Register the tool in `AssistantProfile`** — a tool that is not in the profile
   will never be called. Easy to forget.
4. Optionally add a per-tool card view in `ContentView.swift` (`ToolCallView`
   switches on `call.toolName`); otherwise the generic fallback renders it.

Keep each `@Generable` command enum defined exactly once (in its tool's file);
duplicate declarations across files cause name collisions.

## Build
Xcode is connected over MCP. Build with the Xcode tools and read the diagnostics yourself before claiming something works.
Do not edit `project.xcproj` directly — use the Xcode project-settings tools.

## Conventions

- Swift, tabs for indentation, files named after their main type.
- Device models and shared data are `nonisolated` so tools (which run off the main
  actor) can call them; models `import Observation`.
- `@Generable` is applied to enums/structs whose cases/fields the model can fill in;
  use `@Guide` to describe a field, and `@Generable(description:)` to describe a whole
  command.
- Tools and models return `String` results — these are what the model "sees".
  `description` properties are the model-facing representation of state.
- Small helpers live in `Swift+.swift` (a safe `Array` subscript and a `String.indented`
  helper used to indent the ship description in the profile instructions).

## Current rough edges

- `LifesystemTool` still has commented-out `identifier` arguments (leftover from a
  per-instance design; a single `LifeSupportModel` has no identifier).