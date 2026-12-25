# StandardByLaws: triage charter

## What it is
StandardByLaws is a Swift package of deterministic architecture checks ("bylaws") that enforce the
patterns and precedents the owner set in ProjectTemplate and in crafted work like Afluent. It takes
its lead from swift-bylaws (https://github.com/theblixguy/swift-bylaws). It optimizes for generic
bylaws: ones that hold in any Swift project, whatever libraries it uses.

## In scope
- Generic bylaws for what the owner values: declarative and composable code, dependency injection,
  and readability.
- Bylaws taken from a pattern or precedent in ProjectTemplate (its AGENTS.md house rules above all)
  or in work like Afluent.
- Opt-in groups of bylaws that name a library's symbols, where good architecture can only be proven
  by using them. DependencyInjection, the owner's own framework, is the first.
- What a project needs to choose, run and understand the bylaws: grouping them, reporting a
  violation with its place and its fix, and documentation.
- Tests, mutation specs, DocC and the README for all of the above, and template upkeep
  (`just template-update`).

## Not in scope
- N1. A library-specific bylaw in the generic group, or in `import StandardByLaws`. The owner wants
  those in "a separate group you can opt in to".
- N2. A library-specific bylaw for something a generic one can prove. Naming a library's symbols is
  for "cases where it's only possible to prove good architecture by using those symbols".
- N3. Checks that aren't deterministic: a model's judgment, sampling, or a score that can change
  between runs on the same source.
- N4. Rules with no pattern or precedent of the owner's behind them, such as a general style guide's
  or another team's conventions.
- N5. What a linter does: formatting, letter case, and limits on length or complexity.

## Rules a request must fit
- A new bylaw names its precedent: the ProjectTemplate rule, or the file in Afluent or similar work
  that shows the pattern.
- A house rule's wording isn't enough by itself: run the check over Afluent and DependencyInjection
  before settling it. A bylaw that reports code the owner would defend there is wrong.
- A new bylaw says what source it reports and what it leaves alone, with an example of each.
- A request for a library-specific bylaw says why no generic check can prove the same thing.
- The package keeps to its own bylaws: its API is declarative and composable, and follows AGENTS.md's
  house rules.

## Belongs elsewhere
- Template machinery, and changes to the house rules themselves → ProjectTemplate
  (`github.com/Tyler-Keith-Thompson/ProjectTemplate`).
- Dependency-injection features → DependencyInjection
  (`github.com/Tyler-Keith-Thompson/DependencyInjection`). Async operators → Afluent
  (`github.com/Tyler-Keith-Thompson/Afluent`).
- A violation a bylaw finds in another project → that project.
- Bugs in swift-bylaws → recorded here, never filed there (AGENTS.md, Git).

## Kinds, labels and Ready
- feature: a new bylaw, group or way to run them. bug: a bylaw that reports sound code, misses what
  it says it reports, or gives different answers for the same source. docs: README, DocC, doc
  comments. friction: tooling or workflow pain in this repository.
- No labels are in use.
- Ready needs one change an agent can finish in a session, acceptance criteria a test or command can
  show, and no dependence on an open question below.

## Decisions
D1 to D3 were made when the project was set up, from the owner's words; the owner may change them.
- D1. The bylaws are built on swift-bylaws rather than on an engine of our own. The owner pointed at
  it and asked to "create some bylaws", and the house rules say not to reinvent the wheel. Rejected:
  a separate engine on SwiftSyntax.
- D2. Opt-in groups are modules left out of the umbrella (`NON_UMBRELLA_MODULES` in
  `scripts/modules.py`), so using one takes an import of its own. `DependencyInjectionBylaws` is the
  first. Rejected: a flag on the generic group.
- D3. The first bylaw is `no-shared-singletons` in `SeamBylaws`, which replaced the template's
  `Greetings` example. Rejected by the owner: reporting public classes ("Public types are value
  types"), since a public reference type is right when you want reference semantics.

D4 to D9 were made on 2026-12-25 by the agent working the backlog; the owner may change them. D7 follows
the owner's own answer.
- D4. A library gets an opt-in group when a bylaw with a precedent can't be proven without its symbols,
  and not before. SBL-26 looks for such patterns; Afluent and Mockable are the likeliest. Rejected:
  a group for each of the owner's libraries up front, which would be modules with nothing in them.
- D5. Each library's bylaws are a module of their own, as `DependencyInjectionBylaws` is, so a project
  opts in only to the libraries it uses. Rejected: one module for every library-specific bylaw.
- D6. The bylaws run from a test target with Swift Testing, under SwiftPM or Bazel. Rejected:
  swift-bylaws' command line and plugins too, whose rules files take only a subset of Swift, while a
  bylaw is defined with a result builder and helpers of its own.
- D7. No bylaw has a numeric limit, such as a function's or a file's length. Asked about
  them, the owner said "We aren't building a linter. Those already exist." N5 follows from it too.
- D8. ProjectTemplate should offer StandardByLaws as an option for new projects, and existing projects
  adopt it one at a time, when the owner chooses. Rejected: adding it to every project, since a new
  bylaw arrives with an update and could fail the build of a project that never chose it.
- D9. A bylaw only reports, with a hint that says how to fix it. The fixes so far are design changes,
  such as adding a protocol or taking a dependency, which no rewrite can make. Rejected: automatic
  corrections, until a bylaw has a fix that is the same edit every time.

## Open questions
None.
