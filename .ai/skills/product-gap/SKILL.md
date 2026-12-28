---
name: product-gap
description: Does this product, open-source contribution or side project fill a real gap? Tries to replace it with the best existing substitute, then answers novel, rare, valuable and durable separately, with a verdict per payoff (business · upstream · personal · learning · play). Triggers: /product-gap · "does this already exist?" · "has this been done?" · "is this worth building?" · "should I keep working on this?" · "should this be a PR?" · "am I reinventing the wheel?"
when_to_use: Before the next weekend or dollar goes in — a new idea or work already built. A verdict on one idea: not a landscape survey (research), not attacking a plan already chosen (argumentation §Steelyman), not sizing the build (estimation), not sequencing accepted work (planning), not whether a piece of writing adds anything (writing-gap).
---

# Product Gap

If this vanished tomorrow, who would miss it, what would they use instead, and what would that cost them? `research` maps a field; this owns the verdict on one idea; `planning` owns what follows a yes.

**Evaluative · read-only.** Judge the next investment — time already spent buys evidence, not an obligation. Verdict before encouragement: the default failure is agreeing with the builder.

## Baseline
- **Name the payoff first** — business · upstream contribution · personal utility · learning · play; mixed → judge each. A great weekend need not be a company, and rebuilding the wheel is a fine way to learn wheels.
- **Freeze the job before searching** — who, in what situation, needs what outcome, under which hard constraints, each with its reason. A spec copied from the solution guarantees a field of one.
- **Shipped vs imagined** — mark each decisive capability demonstrated · claimed · proposed, and compare like maturity; a roadmap cannot beat a working tool.
- **Known rivals in first** — ask which substitutes the builder already ruled out and why; rediscovering them is not a finding.

## Try to replace it
Search discipline — vocabulary ladder, opened-not-remembered, saturation stop — is `research` §Prior-Art; permission stays `research`'s internet gate. This adds where to look.
- **Search the complaint, not the pitch** — registries and marketplaces · the incumbent's native features, plugins and issue tracker (declined requests) · forums where the job is discussed · scripts, spreadsheets and doing nothing.
- **Make the rival win** — rebuild the cheapest credible end-to-end workflow from current docs, releases or code; cite the step that works or breaks. A dead repo is prior art, not a substitute; a similar name is neither.
- **Walk the idea maze** — who tried, why they stopped, what changed since. An empty field with a graveyard is a tarpit: it looks unexplored because it keeps failing for one structural reason. Name that reason, or the change that removes it.
- **Demand is past behavior** — repeated workarounds, payments, forks or requests from independent users. "I'd use that" and stars measure attention.

## Subtract
- **Novel** — what mechanism, combination or result survives removing the name and interface? Prior art defeats priority, not usefulness.
- **Rare** — how many independent, working paths exist for this user? Collapse reskins of one solution; separate rare capability from poor discoverability.
- **Valuable** — same task, net of setup, migration, trust and upkeep: how often, how costly, who pays? Remove the unusual feature — would anyone change their choice? Narrow and deep beats broad and mild.
- **Durable** — what stops the incumbent, the platform or the next model release from closing it in one changelog entry? Name the dependency (API · terms · model) that could revoke it. A gap that closes itself is a timing bet — fine for a weekend, fatal for a business.
- **Gap type** — insight (unseen) · schlep (seen, avoided) · timing (newly possible) · access (exists, not for this user, price or platform) · quality · none. The type predicts the durability: schlep and insight outlast timing.
- **Why you** — what does the builder know, hold or tolerate that others lack? A gap anyone could fill stays open because nobody wants it, or is about to close.

## Choose the smallest form
- **Business** — user, payer, route to the first ten, evidence of commitment. Pain without a buyer earns a demand test, not a verdict.
- **Open source** — upstream scope, contribution policy, issue history; prefer docs → config → patch → plugin over a new maintenance burden, and name the incompatibility that justifies a fork.
- **Personal · learning · play** — future use against build plus upkeep; name the experiment, timebox it, define done. Would it still pay at zero users?
- **What the yes displaces** — `planning` §Prioritization; the hours come from somewhere.

## Output
```
## Product gap: <idea> (<payoffs>)
<Build | Contribute | Reuse | Timebox | Test | Stop> per payoff — <why> · confidence <level, from coverage>
Job: <user / situation / outcome / constraints>
Coverage: <depth · queries · surfaces · as of> — not checked: <…>
Closest substitute [link · last release] | works | first material difference | evidence
Novel: <…> · Rare: <…> · Valuable: <net gain, to whom> · Durable: <what closes it, when>
Gap type: <…> · Why you: <…> · Strongest case against: <…>
Next test: <cheapest check · budget · pass / stop> → logged: `diagnostic` §Decision-Journal, check-in <date>
```

## Gates
- Verdict per payoff, each against a substitute opened this session; none found → "none found in <coverage>", never "none exists".
- Novel · rare · valuable · durable answered separately — no aggregate score; a rare nuisance is still a nuisance.
- Strongest case against stated before the recommendation; the evidence that would reverse it named.
- Inapplicable branch → `N/A: <why>`; missing evidence → `Unknown: <what would settle it>`.
- Hand-off named: Build → `planning` · Contribute → upstream, then `governance` · Timebox → `estimation` · contested → `argumentation` §Steelyman.
