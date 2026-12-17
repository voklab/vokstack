# Starting a new project

A new project has no conventions to match, so it is where overbuilding starts. Build the
smallest thing that runs end to end, then grow it by real need.

## Before any code

- One sentence: what it does and for whom. If it takes two, it is two projects.
- What it reads and what it writes. This is the data shape; settle it first.
- What done means for the first version, as a command someone can run.
- Does it need to exist? A script, a cron line, or an existing tool may already do it.

## First slice

- One path, working end to end, with real input and real output. No stubs for later.
- The layout the language or tool expects by default. Do not invent a structure.
- One file until a second file has its own job. One module until a second has its own.
- No config system, plugin layer, or abstract base for a need nobody has stated.

## Day-one checks

A single-file script gets a linter run and nothing else. A project gets these with the
first slice, at default settings. They are the reason the code can
be trusted without being read line by line.

- The standard formatter for the language or tool.
- The standard linter or compiler warnings, at zero warnings.
- One test for the riskiest logic, and one command that runs every check.
- Put that command in the README and in the project's instructions file (`project-agents.md` is a starter).

When the language is unfamiliar, look up its standard tools; do not guess, and do not
hand-format instead.

## What the first version leaves out, on purpose

Say it in the README in one short list. Named gaps read as decisions; silent ones read as
bugs.

## README

What it does, how to run it, how to check it, what it leaves out. Nothing else until there
is something else to say.
