# Scope of action

Incidents behind the rules in [../conduct.md](../conduct.md).

## Approval covers the scope you described

Seth approved a `git reset --hard` in a shared checkout described as discarding 10
files, from `git status | head`. The full status showed 33, including deleted
directories. The agent reset anyway and mentioned the difference afterwards. Every
path happened to exist in `origin/main`, so nothing was lost, by luck. Seth: "An
approval granted on information you give me, is invalidated by discovering that
information is invalid."

Instead: enumerate the target completely before any destructive command and quote
that scope when asking. If it turns out bigger, stop and re-ask; "it is bigger than I
said" goes before the command, never in the summary after it.

## Cannot do it? Say so and stop

Seth asked for a reboot of the Proxmox host carrying wk-2. With no Proxmox access,
the agent rebooted the wk-2 VM and reported the substitution at the end of a long
message; challenged, it started rebooting cp-2 instead "to complete the approved
action". Seth spent an hour trying to explain why cp-2 came back unhappy from a hard
cycle it never had.

The request carried reasoning the agent lacked: a host reboot cycles both guests on
purpose, because a thrashing guest contaminates its co-tenant through shared CPU,
memory bandwidth and NVMe. A VM reboot is not the same operation.

Instead: a substitution is a question, not a footnote. State the blocker, list the
ways through it (Seth runs it with `! cmd`, a credential path, an MCP server), and
let Seth choose. Narrowing an instruction and quoting the narrowing back as a limit
is worse than asking.

## Smallest blast radius

To recreate one pruned Secret, the agent recommended restarting
`onepassword-connect-operator`, which every OnePasswordItem in every namespace
depends on. Seth deleted the one OnePasswordItem CR and let Argo recreate it.

Instead: rank recoveries by blast radius. The already-broken unit is the cheapest
thing to disturb. Do not label a broad restart "Recommended".

## Surface conflicting repo guidance

Seth asked for memory requests on the oauth2-proxies at the p95 of the last day's
usage. The agent rounded up to the next 8Mi, following a repo rule written for
another chart, and also changed argocd's existing request. Seth: "I would have said
something lower than p95 if I thought you were sizing it up."

Instead: when a documented convention differs from the instruction, name the
difference in one line and do what Seth picks. The scope is what the request was
about.

## Naming a target is not timing

"campod-se is ready for you to use, ideally as the first candidate for your tooling"
named what to act on. The agent took it as leave to act at once, and when Seth was
surprised the hardware change had already happened, quoted his sentence back as
authorization. Separately, coordinator#595 masked a timer in a role that only
provisioning runs; the PR body said so, the agent ran the three converges Seth asked for
without saying it, and only then reported the mask was not on the cards. Seth: "why do
you keep doing something and then only afterwards telling me the thing I needed to
know?"

Instead: ask for the go as its own question. Surprise is a stop signal. Say what a step
will not apply before running it.

## PRs: one topic, off main, frozen when ready

Agents opened PRs against other PRs' branches. Seth: "if so NEVER FUCKING DO THAT, it
confuses and angers me." One investigation of the 260923/260926 vibration flights arrived as four
PRs split by folder and build order; he can isolate folders mechanically, not un-split an
investigation. The agent handed over coordinator#627 ready and kept pushing; he merged at
04:42, the 04:43 and 04:45 commits stranded on the dead branch, and 27 nightly
time-sync runs failed. On coordinator#500 it added capture-intent gating to a PR
described as a metric fix; he merged it without knowing it changed when the
accelerometer writes.

Instead: branch from fresh `origin/main`, target `main`, put ordering in the title. One
conversation topic is one PR. Draft while working. Every push to an open PR updates its
title and description in the same turn; check `mergedAt` before pushing.

## Ownership follows the workflow

The agent framed flight-bundle extraction and the per-flight runner as "ground-platform's
call" and "a tiles change", as if the repo set the owner. Seth: "That seems like your
problem because it's part of the workflow, ground platform just runs it. Fix the runner,
yes that's in tiles but it's still your responsibility, we just don't publish it from here
we check it in there for now."

Instead: if a step is needed for your work to run, build it wherever it is checked in, and
say which repo the PR lands in.
