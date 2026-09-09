# RuboCop conventions for robot_lab_project

These rules apply across all gems in this workspace. Each gem shares a
consistent `.rubocop.yml` derived from the same template.

## Established style — do not fight these

These cops are intentionally disabled project-wide. Never re-enable them
inline or suggest doing so:

- `Style/StringLiterals` — both `'single'` and `"double"` quotes are acceptable
- `Style/Documentation` — no class/module doc comments required
- `Style/FrozenStringLiteralComment` — Ruby 4.0 freezes strings by default
- `Style/IfUnlessModifier` / `Style/RescueModifier` — guard-clause style preferred
- `Layout/ExtraSpacing` / `Layout/HashAlignment` — visual alignment is acceptable
- `Naming/MethodParameterName` — single-char params (`c`, `e`, `n`) are fine
- `Naming/PredicatePrefix` / `Naming/PredicateMethod` — `has_?` names are conventional here
- `Lint/UnusedMethodArgument` — framework methods accept args for API purposes
- `Layout/LineLength` (Max: 140) — 140 chars is the project limit, not 80

## Metric thresholds — explain before disabling

These are looser than rubocop defaults, tuned for framework-level code. If a
method still exceeds them, surface it with reasoning instead of adding a
`rubocop:disable`:

- `Metrics/MethodLength` Max: 35 — orchestrators and dispatch methods can be
  long; explain why extraction would hurt readability
- `Metrics/AbcSize` Max: 40 — complex multi-branch framework methods
- `Metrics/ClassLength` Max: 650 (Robot), 600 (others) — the core Robot class
  is intentionally the central object; extraction to modules is preferred over
  raising the limit further
- `Metrics/CyclomaticComplexity` / `Metrics/PerceivedComplexity` Max: 20

## Cops that must NEVER be silenced

Do not add `# rubocop:disable`, `# rubocop:todo`, or per-file `Exclude:` for
these. If a violation surfaces, surface it and wait for direction:

### Lint/Debugger
This project uses `debug_me` (never `puts`, `debugger`, or `binding.irb`).
A stray debugger statement shipped to production is a real bug. If you see
one: remove it and use `debug_me { :var }` instead.

### Security/Eval
`eval` is a security hole. If the code genuinely requires dynamic evaluation,
surface it with a full explanation of why alternatives don't work.

### Lint/SuppressedException
Swallowing exceptions hides bugs. If a rescue block is intentionally empty
(e.g. a best-effort cleanup), add a comment explaining why — but do not
silence the cop.

## Cops that need judgment — surface, don't guess

### Metrics violations that would require structural change
If fixing a metric violation would require extracting behavior that is
tightly coupled to surrounding context, surface the trade-off. Readability
beats the cop.

### Lint/ConstantDefinitionInBlock
Allowed in `test/**/*` and `Rakefile`. In lib code, surface with context —
sometimes it's intentional (DSL pattern, frozen constant in a block).

### Style/RescueStandardError
Disabled project-wide, but if you encounter `rescue => e` with no specific
exception type in lib code, note it — it may be worth making more specific.

## Debugging: always debug_me, never puts

If you need to add debugging output, use the `debug_me` gem:

```ruby
require 'debug_me'
include DebugMe

debug_me { :my_var }            # labeled variable
debug_me { %i[var1 var2] }     # multiple variables
debug_me "Some message"         # string to STDOUT
```

Never use `puts`, `p`, `pp`, or `$stderr.puts` for debugging — they leave
no trace of why they were added and are easy to miss in review.
