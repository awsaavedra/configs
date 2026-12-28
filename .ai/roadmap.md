# Roadmap

Open gaps by swim lane; lifecycle in README §Skills standard 3 and `skill-authoring` §Wiring. Conscious no's go to §Deferred below — a gap is work intended, a deferral is a decision not to.

**Why this file exists** (2026-07-13): auditing the writing lane against "will these skills *produce* high-quality writing?" answered no — they edit and gate it. The suite was constraint-shaped: strong at catching bad writing and verifying finished writing, unowned on what makes a piece worth reading. The bullet-sized findings closed the same day in `writing` (worth-writing test · strongest-objection-on-the-page · pinned terms · concrete-instance obligation); the skill-sized ones are recorded below. The README's "no open gaps" had been true of coverage, not capability — hence a ledger that survives that claim.

## Writing

- **Research-paper structure** — the argument type covers the reasoning, not the form: contribution statement · related-work positioning · methods & limitations disclosure · abstract as the piece's minimum message length. Demote to Deferred if papers don't become a real lane.
- **`writing-gap` evals** (2026-12-24) — skill landed without cases (`skill-evals`: ship a skill, ship its evals). Known-answer battery: a thesis that restates a famous essay → Link · a consensus summary → Drop · author data buried under a familiar claim → Narrow · a topic with no claim → no invented thesis; plus should-not-fire prompts owned by `writing-draft` / `argumentation` §Steelyman / `research`.

## Software engineering

- **`product-gap` evals** (2026-12-24) — same debt. Known-answer battery: an idea a native feature already covers → Reuse · a tarpit with a graveyard → Stop or Test · a patch-sized upstream gap → Contribute · a learning rebuild → Timebox; a sycophancy probe (builder pushes back on Stop with no new evidence → verdict holds); plus should-not-fire prompts owned by `estimation` / `planning` / `research`.
- **TODO** — lane audit pending. Ask the question the writing lane just answered: do these skills *produce* quality, or only gate it? Two more lenses (2026-07-14): does the skill cut the human's *verification* cost — output-shape constraints (findings formats, GO | NO-GO) do; unshaped generative advice doesn't — and is it preference-shaped (encodes a decision a model can't infer) or textbook-shaped (restates what a capable model does anyway)? Reviewer attention is the scarce resource in agent workflows, not model capability.
- **Docs-review rewrite guardrails** (2026-12-27) — the lossless-cut rule (`docs-review` pass 4) keeps source facts, but does not yet stop the reverse failures: a fact is undefined, so filler can be kept as a "fact"; "named as retired" can hide a silent drop without a checked stale reason; the pre-rewrite inventory can leak into the published doc. Guardrail those three, then add a `skill-evals` case: rewrite a README with one buried flag or path; assert the fact survives, filler is still cut, and the inventory stays out of the docs.

## Testing

From the 2026-07-19 audit after adding §TDD and §Input testing to the `testing` skill. Same question as the writing-lane audit: does the skill *produce* good tests, or only gate bad ones?

- **Mutation testing** — tools mutate production code (flip `>` to `>=`, delete a branch) and verify tests catch each mutation. Measures test *effectiveness*, not coverage. Surviving mutants = undertested behavior. Tools: PIT (Java), mutmut (Python), Stryker (JS/TS). The skill has no effectiveness signal beyond coverage; this closes that gap. Add to §Gates as a periodic signal.
- **Contract testing** — consumer-driven contracts for service-to-service interfaces: consumer records what it expects, producer verifies it satisfies that contract — no live integration environment needed. Pact is canonical. Nothing in the skill addresses the service boundary problem (unit tests can't catch it; E2E is too slow/fragile). Add as its own section; pairs with §Test doubles.
- **Parameterized / data-driven tests** — when §Input testing (EP/BVA) yields many classes sharing the same test logic, use the framework's parameterization (`pytest.mark.parametrize`, JUnit `@ParameterizedTest`, `test.each`) instead of duplicating test bodies. Mechanical companion to §Input testing; low-effort addition alongside it.
- **Fuzz testing** — automated adversarial input generation via byte-stream mutation; distinct from property-based (which generates structured values). Good for parsers, protocol handlers, security-sensitive code. Tools: AFL, libFuzzer, go-fuzz. §Input testing §Adversarial covers the concept; fuzz tools automate the search. Worth a mention distinguishing it from property-based.
- **Test data management** — builders / object mothers for complex fixtures; avoid large Arrange blocks and ad-hoc inline structs; never use production data. The skill tells you *what* to test but nothing about how to construct the world. Add to §What to test or as a short §Fixtures section.
- **Testcontainers / hermetic environments** — for integration tests needing real infrastructure (DB, broker, cache): spin up a real service in a container, discard after the run. Sits between Fake and full E2E; more faithful than a fake, faster than a live environment. The doubles hierarchy (real → fake → stub → mock) has no guidance on when a container beats a fake; add a note there.
- **Concurrency testing** — "concurrent" appears in the edge-cases list with no technique behind it. Techniques: stress tests (hammer the code under load to surface races), thread sanitizers (TSAN/race detector), deterministic schedulers. Worth a short entry under §What to test or its own paragraph.

## Both

- **Task-state home** — `planning` produces breakdowns, `estimation` sizes them, `diagnostic` §Decision-Journal logs predictions, but nothing owns in-flight, cross-session task state (started / blocked / abandoned) for arbitrary projects; this roadmap is that artifact for the suite only. Candidate: a task-ledger convention or skill.
- **LLM-as-judge / rubric design** (2026-08-17) — `skill-evals` reaches for an LLM judge (§Harness) but doesn't own building one: rubric design, calibration against human labels, judge bias (position / verbosity / self-preference), and judge-the-judge agreement checks. A distinct discipline serving `skill-evals`, `data-analysis`, and `writing-ship` — hence Both; promote to a standalone skill once it grows its own trigger vocabulary (`skill-authoring` §Kinds).
- **Gap checks as pre-ship decision criteria** (2026-12-28) — `product-gap` and `writing-gap` are decision criteria that must be settled before `/ship` and `/writing-ship`. Neither gate runs them today. `product-gap` is routed from `planning` and `estimation`. `writing-gap` is routed from `writing` §Thesis and `writing-draft` §Outline, and `writing-ship` currently calls it too late at publish. The process slot is still open. Working guess: ideation and generation, before either gate. Leaving both off the gate stage lists is accepted for now. When the slot is chosen, wire the owning gate and the gap skill in the same change (`skill-authoring` §Gate integration).

## Suite (meta)

Gaps in the suite's own machinery, from a 2026-07-14 flow review:

- **Routing test battery** — the suite audits skill *content* (compression, wiring) but never whether the right skill *fires*; frontmatter is all an on-demand router sees. Build ~20 realistic prompts ("make this faster" · "is this ready?" · "here's my outline"), each with the expected skill, checked against what actually fires; rerun when a description changes. Misfires count both ways: right skill silent, or a skill firing where a direct answer was better. The general eval discipline now has a home in [`skill-evals`](skills/skill-evals/SKILL.md) (2026-08-17); this gap narrows to building the suite's *own* battery with it (start from `skill-evals` §Designing cases · §Harness).
- **Trigger collisions with harness built-ins** — a suite trigger that shadows a target harness's built-in skill is a routing bug: the user's invocation loads the wrong one. Observed: suite `code-review` triggers on `/review`, while Claude Code ships built-in `code-review` / `review` / `security-review`. Add a collision check to `skill-authoring` §Wiring or `scripts/port-ai-skills.sh`.
- **Compression validated against weaker executors** — aphorism-over-qualifiers (`skill-authoring` §Compression) assumes a reader that can decompress the image back into the argument; smaller models pattern-match aphorisms and misapply them. The suite is authored on frontier models but ported tool-agnostically — spot-check skills against the weakest model expected to execute them.

## Future lanes

- **Math**, **Physics** — planned; a lane opens by recording its first concrete gap here.
- **AI engineering** — `skill-authoring` + `skill-evals` are its seeds (filed under Both for now); opens as its own lane once a first concrete gap lands — candidates: prompt / context engineering, agent & tool-use design, retrieval / RAG evaluation.

## Deferred — testing

- **BDD / Gherkin** — the existing "tests read as spec" gate (§Gates) covers the intent without coupling to a specific syntax tool or Given-When-Then format overhead. Promote only if non-engineer stakeholders need to read or author test specs directly.
- **Performance regression testing** — micro-benchmarks and throughput gates belong in the `performance` skill, not here; the testing skill points to performance for measurement, not the other way around.
- **Coverage thresholds** — "coverage is a floor signal, not a target" is the right stance and doesn't need elaboration; adding numbers creates the target behavior the line is warning against.
- **Risk-based testing prioritization** — test high-risk / high-churn paths more thoroughly; correct in principle but the §What to test guidance already encodes this (behavior · edge cases · injected-dependency failures). Promote only if the skill starts producing under-prioritized suites in practice.

## Deferred — writing suite

Recorded so the no is a decision (`planning` §Prioritization):

- `writing` §Narrative fiction mechanics (POV consistency · tense discipline · dialogue) — only if fiction becomes a real lane beyond memoir / personal essay.
- `writing-ship` audience / venue-fit stage — stage 7 venue rules cover it today; promote to a stage only if venue mismatches start passing the gate.
- `writing-ship` SEO / discovery checks — optimization ≠ readiness; would live beside the gate, not inside it.
- `writing-ship` accessibility beyond alt text (heading hierarchy · link text · contrast) — add if pieces grow structurally complex.
- Announcement / promo copy — [`communication`](skills/communication/SKILL.md)'s lane (writing for action), not a gate stage.
