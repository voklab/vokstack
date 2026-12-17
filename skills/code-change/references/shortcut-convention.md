# The shortcut marker

A deliberate simplification with a known limit is marked where it lives, in the
file's comment style:

    # shortcut: <ceiling>; <upgrade trigger>
    // shortcut: in-memory queue; move to broker if consumers multiply
    -- shortcut: full table scan; index when rows exceed ~100k

Harvest the whole ledger with one grep, in any runtime:

    grep -rnE '(#|//|--|<!--) ?shortcut:' .

## What qualifies

A deliberate engineering trade with a nameable ceiling and a nameable trigger to
revisit it. Not a bug, not a missing requirement, and never a cut to validation,
data-loss protection, or security; those are not shortcuts, they are defects.

## Good and bad markers

    # shortcut: global lock; move to per-account locks if throughput matters (good)
    # shortcut: simplified for now                                           (bad: no ceiling, no trigger)

A marker naming no ceiling or trigger rots silently; it has degenerated into a
`TODO`. A shortcut whose ceiling cannot be named is a guess, not a shortcut:
either name it or build the fuller version.

## Relationship to TODO/FIXME

`TODO`/`FIXME`/`HACK` without a tracking reference are untracked deferrals; do not add
them. A `shortcut:` marker is the tracked form: it carries its own revisit condition in
place.
