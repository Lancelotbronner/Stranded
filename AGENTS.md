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
- **`Ship`** (`Models/Ship.swift`) is the single source of truth for ship state: an
  `@Observable final class` with a `static var current` singleton. It holds subsystems
  (thrusters, fuel tanks, airlocks, lifesystems, navigation), each `@Observable` and
  `CustomStringConvertible` so it can render itself as text for the model. Each
  subsystem implements `apply(command) -> String` — it is both mutable state and the
  backend that a tool calls into. The top-level `Ship` class is pure state (it has no
  `apply` of its own); all commands flow through the per-device tools.
- **One tool per device** — the `Tools/` directory holds a `Tool` for each ship
  subsystem: `AirlockTool`, `LifesystemTool`, `NavigationTool`. Each tool owns its
  `@Generable` command enum (e.g. `LifesystemCommand` lives in `LifesystemTool.swift`),
  embeds a short description, and dispatches to `Ship.current.<subsystem>.apply(_:)`.
  There is no longer a monolithic `ShipCommand` hierarchy — the old
  `SendCommandToShip`/`Command.swift` design was removed in favour of these.
- **`Assistant`** (an enum with a static `session`, defined in `App.swift`) holds the
  shared `LanguageModelSession`. **`AssistantProfile`**
  (`Profiles/AssistantProfile.swift`) is where the tools are registered into the session
  and where the *current ship status* (`Ship.current.description`) is injected into the
  `Instructions`, so the model always sees live state, not just per-tool descriptions.
- **`ContentView`** is the UI: a transcript of the session plus a text field; submitting
  calls `session.respond(to:)`.

## Adding a new device

1. Model the device as an `@Observable` type in `Models/Ship.swift` with an
   `apply(_:)` method and a `CustomStringConvertible` `description`.
2. Add it to `Ship` (e.g. `var lifesystems = Lifesystems()`).
3. Create a tool in `Tools/` conforming to `Tool` with a `@Generable` `Arguments`
   struct (mark it `@unchecked Sendable`, as the existing tools do), and define its
   command enum there.
4. **Register the tool in `AssistantProfile`** — a tool that is not in the profile
   will never be called. This step is easy to forget.

Keep each `@Generable` command enum defined exactly once (in its tool's file); duplicate
declarations across files cause name collisions.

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
- Tools and subsystems return `String` results — these are what the model "sees".
  `description` properties are the model-facing representation of state.
- Subsystems marked `nonisolated` so tools (which run off the main actor) can call them.
- Small helpers live in `Swift+.swift` (a safe `Array` subscript and a `String.indented`
  helper used to indent the ship description in the profile instructions).

## Current rough edges

- `LifesystemTool` still has commented-out `identifier` arguments (leftover from a
  per-instance design; a single `Lifesystems` has no identifier).
