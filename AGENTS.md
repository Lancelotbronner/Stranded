# Stranded

A SwiftUI app built on Apple's **FoundationModels** framework. You play the pilot of a
small spaceship; you cannot operate the ship directly, only by talking to the onboard AI.
The AI has *tools* it calls to run ship commands (e.g. opening an airlock) and it decides
what information to relay back to the pilot. The "game" is about whether the AI is smart
and honest enough to keep you alive.

## Architecture

- **FoundationModels** does the LLM work: a `LanguageModelSession` runs with a
  `DynamicProfile` that supplies `Instructions` plus a set of `Tool`s. The model
  calls tools, gets string results, and decides what to tell the user.
- **`Ship`** (`Ship.swift`) is the single source of truth for ship state: an
  `@Observable final class` with a `static var current` singleton. It holds subsystems
  (thrusters, fuel tanks, airlocks, lifesystems, navigation), each `@Observable`
  and `CustomStringConvertible` so it can render itself as text for the model.
  Ship data models (`System`, `Station`, `Airlock`, `Lifesystems`) all implement
  `apply(command) -> String` — they are both mutable state and tool backends.
- **Two tool styles coexist** (migration in progress):
  1. *Monolithic command enum* — `SendCommandToShip` (`Tools.swift`) takes a
     `@Generable` `ShipCommand` enum (`Command.swift`) and dispatches in
     `Ship.apply(_:)`. The command hierarchy is where the AI's "vocab" is declared.
  2. *Per-device discrete tools* — `AirlockTool`, `LifesystemTool` (in `Tools/`)
     each model one ship device, carry a `@Generable` command enum, and embed the
     current device state in their `description` so the model sees live status.
- **`Assistant`** (`Assistant.swift`) holds the shared static `session`.
  **`AssistantProfile`** (`Profiles/AssistantProfile.swift`) is where tools get
  registered into the session.

## The active task: migrating to device-based tools

The commit history shows a deliberate move away from the single `ShipCommand`
hierarchy toward one tool per device. When adding a new device:

1. Model the device as an `@Observable` type in `Ship.swift` with an
   `apply(_:)` method and a `CustomStringConvertible` `description`.
2. Add it to `Ship` (e.g. `var lifesystems = Lifesystems()`).
3. Create a tool in `Tools/` conforming to `Tool` with a `@Generable`
   `Arguments` struct (mark it `@unchecked Sendable`, as the existing tools do).
4. **Register the tool in `AssistantProfile`** — a tool that is not in the profile
   will never be called. This step is easy to forget.

Watch for `@Generable` name collisions: a command enum (e.g. `LifesystemCommand`)
should be defined exactly once. It currently appears in both `Ship.swift` and
`Tools/LifesystemTool.swift` — consolidate into one declaration.

## Commands / Building

This is an Xcode project (`Stranded.xcodeproj`), not a CLI- or script-driven build:

- Open `Stranded.xcodeproj` in Xcode and run the scheme, or
- `xcodebuild -project Stranded.xcodeproj -scheme Stranded`

`FoundationModels` is Apple's on-device model API (requires a recent macOS/visionOS
and a Metal-capable machine), so building for very old targets or in a headless CI
may not work as expected.

## Conventions

- Swift, tabs for indentation, files named after their main type.
- `@Generable` is applied to enums/structs whose cases/fields the model can fill in;
  use `@Guide` to describe a field, and `@Generable(description:)` to describe a whole
  command.
- Tools return `String` results (not structs) — these are what the model "sees".
  `description` properties are the model-facing representation of state.
- Subsystems marked `nonisolated` so tools (which run off the main actor) can call them.

## Current rough edges (WIP)

- `Ship.apply(_:)` only handles `.getShipStatus` and `.navigation`; other
  subsystems are reached through their own discrete tools, not the monolithic path.
- `LifesystemTool` is not yet registered in `AssistantProfile`.
- `LifesystemTool` still has commented-out `identifier` arguments.