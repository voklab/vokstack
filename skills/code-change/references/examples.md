# The principles in different tools

These are illustrations, not rules. The tool changes; the question stays the same: what
is the least logic to own here?

## Declare, don't script

| Tool | Scripted | Declared |
|---|---|---|
| Ansible | a chain of `shell` tasks that test, then change | one module with its parameters |
| Terraform | `local-exec` running a CLI | the provider's resource |
| SQL | a check in application code before each insert | a constraint on the table |
| Linux | a daemon with a sleep loop | a systemd timer |
| Python | a hand-written loop with a counter | a standard-library call |
| Web | a script that toggles a class | a native element or a CSS rule |
| CI | a shell block that parses output | the tool's exit status |

The declared form is often a few lines longer. It is still less to own: the tool handles
the already-done case, the error case, and the second run.

## Fewer moving parts

| Tool | Extra part | Direct |
|---|---|---|
| Ansible | `set_fact` that renames a registered result | use the registered result where it is needed |
| Terraform | a `local` used once that copies an attribute | reference the attribute |
| Python | a temp variable assigned, then returned | return the expression |
| Shell | a temp file between two commands | a pipe |
| Any | a flag variable set in a loop and tested after | return early |

## Guard at the edge

| Tool | Scattered | At the edge |
|---|---|---|
| Ansible | an `assert` task before every step | a condition on the step; one input check at the top of the play |
| Terraform | checks spread across resources | `validation` on the input variable |
| Python | the same `None` check in every function | one check where the value enters |
| API | validation in each handler and again in each helper | validation at the request boundary |

## One pass

Inline while a reader gets it in one pass:

    timeout = settings.get("timeout", 30)

Name it once it takes two:

    stale = [h for h in hosts if h.last_seen < cutoff and not h.maintenance]
    for host in stale: ...

The same test applies to a filter chain, a pipeline, a nested ternary, or a regex: one
transform per step a reader can say out loud.
