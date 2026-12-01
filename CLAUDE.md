@AGENTS.md

## GodotPrompter
Before building a **new** Godot system, check for a matching `godot-prompter:*` skill and use it. This doesn't apply to work inside a system the project already has. `godot-grill` follows the size rule in AGENTS.md: medium-to-big tasks only.

## Delegating to another agent
To delegate to another agent, use herdr: run `hc --skill` first, then `hc run --bg --name <n> [agent_name] "<task>"`. This is the way to call up another agent so its session actually shows up and the user can watch its tool calls and steps. (Only when the user asks, per AGENTS.md.)
