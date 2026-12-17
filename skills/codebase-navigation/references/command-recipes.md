# Command recipes

Paste-ready probes, cheapest first. Each yields a named signal; run the one whose signal the current hypothesis needs. All are read-only.

**Repo root and state:** orientation before anything is trusted.

    git rev-parse --show-toplevel
    git status --short
    git log --oneline -n 10

Signal: where you are, uncommitted noise that is not yours, the shape of recent work.

**Top-level inventory:** gross anatomy from the index, no file contents.

    git ls-files | sed 's#/.*##' | sort | uniq -c | sort -nr | head -40

Signal: which directories carry the code and roughly how much lives where.

**Manifest and entrypoint locator:** the files that declare stack, commands, and agent guidance.

    git ls-files | grep -E '(^|/)(README|AGENTS|package\.json|pyproject|Cargo|go\.mod|Makefile|Dockerfile|compose|\.github/workflows)'

Signal: where the declared build/test/run commands live; the first files a manifest probe should land on.

**Churn hotspots:** where change concentrates historically.

    git log --name-only --pretty=format: | sort | uniq -c | sort -rn | head -20

Signal: the most-touched files are where behavior, risk, and knowledge concentrate; start there.

**Recent activity by path:** is the suspect region hot or fossilized?

    git log --oneline -n 20 -- <path>

Signal: which commits to interrogate next (`git log -S`, `git log -L`; see `debugging-trace.md`).

**Anchor search:** exact terms from the task: error text, symbol, route, config key, test name.

    git grep -n "<exact_error_or_symbol>"

Signal: the ownership candidates. Exact strings first; loosen only when exact returns nothing. Outside a git repo: `grep -RIn --exclude-dir={.git,node_modules,dist,vendor,build} "<anchor>" .`

**Largest files:** the reading-cost map, before any read.

    git ls-files -z | xargs -0 wc -l 2>/dev/null | grep -v ' total$' | sort -rn | head -20

Signal: which files must never be read whole; anything past ~400 lines is read by line range.
