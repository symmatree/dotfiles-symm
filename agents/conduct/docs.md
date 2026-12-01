# Filing and docs

Incidents behind the rules in [../conduct.md](../conduct.md).

## Docs describe the tree as it is

- "In this PR", "planned follow-up" and "next we'll" are stale on merge. A doc that
  restates an issue's roadmap rots when the issue moves; link the issue.
- A plain-YAML `deploy/` dir written "to be kubectl-appliable" before the Helm chart
  existed became dead duplicate config and needed a second PR (#673) to delete. Drop
  scaffolding before the PR, not after.
- Docs written as an argument -- "the point is not X, it is Y", bolded corrections,
  recited measurements -- defend the design against an imagined skeptic. Seth is a
  stricter test than the skeptic and does not need the defense carried in the repo.
  Write what is. No "corrected from" or "this previously said".

## Never invent a rationale

For tiles#749 the agent did not know why Grafana OAuth was wanted, so it wrote a
borgmon/WAN dependency into the issue as Seth's intent. The actual reason was not
having to fetch the admin password from 1Password. Invented reasons later get cited
back at Seth as authority. If the why is unknown, ask, or write only the what.

## Concepts belong in docs, not comments

The agent wrote multi-paragraph essays at the top of `.tf` files -- why `helm_release`
can plan against an absent cluster, taint versus state-rm ordering -- and gave a new
chart no README in a directory where all nine siblings had one. Seth: "a CONCEPT can't
really be described in the various files that implement it, because it's inherently
distributed across them and you don't even know it exists so you would never find
them."

The split: write local intent ("this field matches the value in file X, so the
frontend discovers the backend"). Do not write global intent -- why this package,
which incident, proof the conclusion was right -- which is usually invented for lack
of asking. In tiles#758, `charts/cilium/application.yaml` got twelve lines reciting a
202/202 key measurement where one sentence of mechanism was the fact.

## Disagree to his face, not in the artifact

An agent took every idea Seth would not buy and filed them in coordinator issues as
"open questions": an SD-versus-SSD escape hatch, "the pod may split into its own repo
later", a systemd fallback. "It looks like an agent took every idea I wouldn't buy, and
stuck them into a bug as 'open questions' instead of accepting guidance."

Asked to note in campod.md that a source names Molex 54548-2271 as the Zero's camera
connector, another agent led with Raspberry Pi's weaker "compatible with" note and marked
only Seth's part "unverified" -- a doc saying he was probably wrong, never said to him, ready
to be cited back. Seth: the rule is about how and where you disagree -- "directly, giving me
an option to respond, and not saying yes but then undercutting it in the actual artifacts."

Instead: if you doubt what he says, say so to him and let him answer. Write what he asked
for; what he settles goes in as decided, with his reason.

## An unchecked cell is an unknown cell

`dc88dce` added an "AM32 configurator order" column to the motor table in coordinator's
`docs/rekon10/ardupilot.md`, derived it wrongly, tagged it unchecked, and cited an older
note that said the opposite and was right. On 2026-11-25 an agent quoted the column as
fact and Seth reversed the wrong motor.

Instead: leave the cell empty, or fill it from a check.

## Name the canonical location

"This file is the canonical copy" is copied with the file, so every copy claims it.
Instead: on the source, name where it lives; on each copy, point back to that location.

## Reverse a memory to test it

Seth's test: if the reverse of a memory is a position nobody could hold -- "don't read the
current understanding before changing it" -- the memory records nothing you lacked. You
knew it, and the failure was not thinking critically, which a rule does not fix.
