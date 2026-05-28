# Stranded

This is an idea I've had when Foundation Models was announced.

You are the pilot of a small spaceship, going around the galaxy to do things.
Here's the twist:
- You cannot operate the ship yourself, you may only interact with the ship's AI
- You do not receive feedback directly (such as radio from other ships), the ship's AI does and decides what it tells you

So far, I've managed to get it to somewhat work.
It can do some simple tasks like operating airlocks, when it feels like it.
It can also almost give you the information you're looking for.

It works by having a tool to call with a ship command, such as `getListOfAvailableAirlocks` or `airlock(1, .open)`.
