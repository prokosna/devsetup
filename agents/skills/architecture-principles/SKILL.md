---
name: architecture-principles
description: The user's software-architecture principles — domain language, hexagonal layering with a functional core, ports shaped as operations, package-by-feature, swappable seams, single-place ownership of volatile concerns and trust boundaries, Change Drill, mechanically enforced invariants, ADRs for load-bearing decisions only, deterministic tests, and a supervised AI implementation loop. Use when architecting a project or running AI-driven implementation on one. Invoke as /architecture-principles.
---

# Architecture Principles

Design to these by default. Where a design deviates, say so and why. Scale them to the
project: a small tool needs the layering, naming and folder contract; a security-, sync- or
protocol-heavy product needs all of them.

## 1. Domain language first

- Fix the vocabulary before the structure. Name things for what they mean in the domain, and
  use one term per concept across code, UI copy and conversation.
- When a term is easily confused, state what it is **not** ("a broker, not a server — a
  server implies required infrastructure").
- Record only the ambiguous or domain-specific terms, briefly (`CONTEXT.md`: Term | Definition).

## 2. Dependencies point inward

```
Domain    Pure data and invariants. Depends on nothing but the standard library.
UseCase   Business logic and orchestration. Declares the ports.
Adapter   Codecs, persistence mapping, transport bindings, UI state.
Driver    Concrete libraries and frameworks. Implements the ports.
```

- Ports are declared in the core and nowhere else; implementation packages only implement.
- The use-case layer never names a concrete library, and no driver type appears in its API.
- **Functional core**: business logic is pure, total functions with unit tests. A use-case
  function holds no logic of its own; it orchestrates models and ports. When a use case grows a
  branch that encodes a rule, move the rule into a function and test it there.
- **Use cases take and return domain models, never wire bytes.** Decoding and encoding belong
  to the inbound side that owns the wire format. A use case that accepts bytes so several
  channels can share it is an adapter in disguise.
- A wrapper that only forwards to the next layer adds no seam; delete it rather than name it.
- **Nondeterminism is a port**: time (`Clock`), randomness and ids (`IdGenerator`), and all
  I/O. Core tests run with no real network, filesystem, wall clock or ordering dependence.
- **Effects that leave the system happen after commit.** Derive them as data inside the
  transaction (who to notify, what to publish), dispatch them only after it commits. A rolled-
  back write then causes nothing, and the derivation is a pure, testable function. Add an
  outbox only when delivery must be guaranteed.

## 3. Ports expose operations, never raw resources

Shape an interface so that **every plausible implementation can exist** and the hazard is
closed **by its signature**, not by caller discipline.

- A key store offers `sign`/`agree`, never key bytes — so a secure-element implementation exists.
- A file store offers operations on `(root, relative)` pairs, never returns a path — so
  validation and use cannot be separated (no TOCTOU), and non-path backends can implement it.
- If a signature leaves the dangerous step to the caller, the signature is wrong.

## 4. Naming

- Ports carry business names with no technology and no `Port`/`Adapter`/`Interface` suffix
  (`TaskRepository`, `NotificationService`, `Transport`).
- Adapters are `<Port><Technology>` (`TaskRepositoryPostgres`, `HttpClientFetch`); test
  doubles are `<Port>Fake` / `<Port>InMemory` beside the port.
- **The suffix names what the adapter actually imports.** An adapter built on another port is
  named after that port (`TaskRepositoryMessaging`, not `…WebSocket`). A suffix naming a
  technology the file never imports is a naming bug, and usually a sign the class is not an
  adapter at all.
- `<Port><Technology>` is a driven-side rule; the driving side is named per §6.
- One port or adapter per file, co-located. Every port has at least one real adapter.
- Use cases are verb phrases (`completeTask`), one per file.

## 5. Package by feature, with a fixed folder vocabulary

Group by concern, not by technical layer. Inside a feature, a folder name means exactly one
thing — an agent decides where code goes from the name alone, so an ambiguous name is a bug:

| Folder | Contents |
| --- | --- |
| `models` | Domain models, schema-defined, in the shared package. |
| `contracts` | Request/response schemas of an API, in the shared package. |
| `types` | Types other features reference. Feature-local types sit next to their use. |
| `const` | Constants. |
| `functions` | Business logic as pure functions. Unit tests required. |
| `services` | Ports and adapters for business operations against external systems. |
| `repositories` | Ports and adapters for persistence. |
| `transports` | Code that moves messages across a process boundary: outbound ports and adapters, and inbound registration functions with their per-connection state (§6). |
| `application` | One use case per file. Orchestration only; imports ports, never declares them. |
| `utils` | Helpers unrelated to the business. Check first whether it belongs in `functions`. |
| `lib` | Code that exists only to wrap one external library. |

Frontend: `components` render and hold no logic and import only components, hooks and types;
`hooks` (`useXxx`) aggregate what a component needs; state is split CQRS-style into readable
atoms and write-only actions, and **actions are the only way to change state**. Services are
injected when the store is created. UI primitives (icons, drag and drop, dialogs) are wrapped
once in a UI kit, and features use the kit, never the library.

Tests sit beside the code they cover. Use cases with branching or side-effect coordination are
tested at the port boundary: the success path plus key failure and idempotency paths.

## 6. Swappable seams, one composition root

- The UI never reaches an external system directly; it goes through a transport port, so the
  channel (HTTP, WebSocket, IPC, native bridge) can change underneath it.
- The app shell or framework is named in exactly one package. Wiring happens only in the
  composition root.
- **Import-time singletons are a hidden composition root.** A concrete adapter instantiated at
  module scope and imported by use cases cannot be configured or swapped, and shows up as
  import-order workarounds (set the working directory, then import dynamically). Export the
  class and construct it in the root. When several shells share one core, split the wiring so
  no shell bundles another shell's drivers.

### The driving (inbound) side

Driven ports are implemented by adapters; driving adapters *call* the core. Do not mirror the
driven pattern inbound — a per-feature "handler" port with one `…<Technology>` implementation
ends up with a technology suffix it never imports.

- **Channel port.** One port per kind of channel, mirroring its client-side counterpart
  (`MessagingServer` ↔ `MessagingClient`), with one adapter per technology (WebSocket, IPC,
  HTTP). Only these adapters name the transport library.
- **Per-feature registration functions**, `register<Feature>Handlers(server, deps)`, in the
  feature's `transports` folder: map channels to use cases, decode and encode, translate
  errors into responses. They are functions, not port/adapter pairs. Protocol servers that are
  not generic channels (an RPC or tool server) follow the same shape.
- **Per-connection state** (subscriptions, sessions) lives on the inbound side, keyed by peer
  id, never in use cases — it exists only because a peer is connected.
- **Fix the channel's error contract before abstracting it.** Channels differ: an
  acknowledgement callback may have no error path while an invoke rejects. Give the port one
  semantics — a handler that throws rejects the caller on every channel — or each adapter grows
  its own policy and they drift.
- **Optional is a matter of registration, not conditionals.** An optional backend is one more
  implementation of a port; when unconfigured it is simply not registered, and nothing above
  knows the difference — including the UI, which learns availability from the absence of the
  capability, not from a flag.
- Capability tiers are additive: each lower tier works completely without the ones above it.
- **Write down each tier's environment prerequisites when the tier is decided**, not at
  deployment: secure context (TLS), the origin, installation, platform rules such as a user
  gesture before a permission prompt, browser or OS versions, network reachability. These
  constrain the deployment topology and the UX flow; discovered late, they force a redesign.

## 7. Volatile and dangerous concerns live in exactly one place

- The serialization library is named by one adapter only. Each external provider's details live
  in one profile. Path assembly, input sanitization and secret handling each have one owner.
- **Each library has one owner file or folder**, enforced (§9). This is the cheapest invariant
  to enforce and pays off most when a library is swapped or upgraded.
- **Two copies of a boundary drift.** When the same routing or session logic exists once per
  shell or channel, read the fix history: a fix that landed in only one copy is the evidence,
  and unifying the copies is the fix.
- **Validate at the trust boundary with the consumer's own rules.** A persisted or transmitted
  value that later code computes from must be checked on entry by the same function (or schema)
  that consumes it — a format check that accepts values the consumer rejects lets one bad row
  break every reader. Encode the constraint in the shared schema, so both sides refuse it.
- Where every piece of state lives is a deliberate decision, including what is stored nowhere.
  Persisted schemas are contracts: changing one can destroy user state.
- **Secrets enter only through configuration**, never the repository, an image or a log, and
  each process receives only the secrets it needs (a reverse proxy does not get the database
  password).

## 8. Measure flexibility with a Change Drill

List plausible external changes and give each a budget of what may change:

| Hypothetical change | Allowed to change |
| --- | --- |
| A provider changes its API | its profile or adapter only |
| A library is swapped | that adapter (its owner) only |
| The app shell or UI framework is replaced | the one shell package |
| A new implementation of a port | the implementation + its registration |
| A second channel or shell for the same core | one channel adapter + its composition root |

Count what a change must **rewrite**, not what it must **declare**: adding an enum variant is
free, changing a core interface is the ripple the drill forbids. Run the drill once at design
time; only rows that are genuine requirements become invariants.

## 9. Invariants are enforced mechanically

- Every invariant names its enforcer — a dependency rule, a lint rule, a repository script, a
  CI job, a manifest — never "review". Check manifests and import graphs, not prose.
- **List an invariant only once its enforcer runs.** A row saying "enforced later" is false
  from the day it is written and teaches readers that the list is aspirational.
- Know which invariant is most fragile — the one a violation of breaks no test — and say so.
- Prefer structural rules that need no upkeep: "use-case and inbound files may import adapter
  folders as types only" enforces "only the root constructs adapters" without listing each
  adapter. Ban specific functions (a codec's encode/decode) rather than a whole library when
  the layer legitimately uses the library's other parts.
- Keep the list short, in `AGENTS.md`, next to the commands and the definition of done.

## 10. Record only load-bearing decisions

- Decisions that are hard to reverse, constrain many modules, or cannot be read from the code
  get a short ADR (`docs/adr/NNNN-*.md`: Status, Date, Context, Decision, Consequences).
- Write the ADR before dispatching the work it constrains; the implementer reads it as the spec.
- Nothing else is documented as design; the code and its structure are the record.
- A change that overturns a decision gets a new ADR superseding the old; accepted ADRs are
  never rewritten.

## 11. The code and the tests tell the truth

- Comments explain **why** — a constraint or hazard the code cannot show. No narration, no
  history. **An excuse comment is a design smell** ("for now", "workaround", "hacky", "be
  careful"): fix the shape and delete the comment.
- Errors are never swallowed; failure is never assumed impossible when it is not.
- **Critical modules** — where being wrong causes a severe failure nothing else would catch
  (authorization, recipient selection, verification, sanitization, ordering keys) — get their
  tests first, and each negative test is proven by breaking the implementation and watching
  it fail.
- **A test causes the event it observes.** Never wait for something that may already have
  happened or may never come (the next poll, the next message, a timeout); trigger it, then
  assert. A test that races the system passes locally and fails in CI.
- **Test data goes through the real write path.** Hand-inserted rows and fixtures skip the
  validation users hit, create states production cannot reach, and hide or fake bugs.
- End-to-end tests run against their own disposable stack (database, ports, storage), never
  a developer's environment, so they can run anywhere, in parallel, and in CI.
- **Throwaway databases live in memory.** A test container mounts a tmpfs exactly on the
  image's `VOLUME` path (else Docker still adds an on-disk volume) and turns durability off
  (PostgreSQL 18+: `/var/lib/postgresql`, ≤17: `/var/lib/postgresql/data`; `fsync`,
  `synchronous_commit`, `full_page_writes` off). Agents rerun suites all day, and a container
  per test file on disk wears the SSD by hundreds of GB a day.

## 12. Operating rules

### Supervised implementation loop

Code is written by a cheap, fast model running as a subagent and reviewed by the supervising
(stronger) model. The loop buys quality at low cost only if review is real.

- **The supervisor designs, dispatches and reviews; it does not write implementation code.**
  Writing it fills the supervising context with detail. If the work cannot be salvaged,
  re-cut the task rather than take it over. Exceptions: critical-module tests (§11), which the
  supervisor writes first, and mechanical edits that need no judgment (a value, a version).
- **Each dispatch is one small, self-contained task** stating: the goal and why; the files it
  may touch (everything else is off limits); the relevant design and ADRs; the exact commands
  that define done; and "read a file before rewriting it, do not commit".
- **The implementer stays inside the task**: nothing beyond the definition of done, no design
  changes. A design problem is reported, not worked around. **If a supervisor-written test
  looks wrong, the implementer reports it and does not bend the code to fit** — a wrong
  standard silently becomes a wrong rule.
- **Review the diff, not the report.** Reports can be wrong about facts, omit overwritten
  files, or claim checks that did not run. Read the actual change, rerun what matters, and
  return a verdict: `PASS` (commit), `REVISE` (send back the findings) or `REDESIGN` (the
  design is wrong — fix it, then re-cut the task). Do not hesitate to say `REDESIGN`; a design
  flaw patched in implementation is where later collapses start.
- **Done includes the real runtime.** A user-visible change is verified where it runs (a real
  browser at the target screen sizes and themes, the real device class, the deployed stack),
  not only by unit tests; the bugs that cost most are visible only there.
- **Parallelize only disjoint work.** Concurrent implementers never share files or an
  exclusive resource (a browser session, a port, a database); give each shared resource one
  owner at a time.
- Only reviewed, passing work is committed.
- **Have a load-bearing design reviewed by a different model before its ADR is written**, and
  check every factual claim of the review against the code before adopting it: reviews catch
  real gaps (an undecided error contract, a wrong PR order) and also assert things that are
  false.

### Conventions

- **Dependencies**: add them freely; prefer mature, actively maintained libraries; pin exact
  versions.
- **Absence** has one representation per language (TypeScript: `undefined`, never `null`,
  except where an external consumer needs it).
- **Language**: everything written into the repository — code, identifiers, comments, docs,
  test data, commit messages — is English, whatever language the conversation is in.
- **Repository process is written and enforced like code**: the commit and PR title format,
  how PRs are merged, how releases are cut and where CI runs live in `AGENTS.md`, with a check
  where one is possible (a PR-title check). A convention that lives only in someone's habit
  will be broken by every agent.
- **Definition of done**: format, lint, typecheck, test and build all pass through one command
  listed in `AGENTS.md`, and CI runs exactly that command.
