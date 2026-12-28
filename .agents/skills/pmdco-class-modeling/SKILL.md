---
name: pmdco-class-modeling
description: Create and refactor classes in the PMDco core ontology — adding classes, re-parenting, writing/cleaning logical definitions, deprecating terms. Use when modifying src/ontology components, changing the class hierarchy, or touching PMD_ terms in materialdigital/core-ontology.
---

# PMDco class modeling

PMDco (Platform MaterialDigital Core Ontology), namespace `https://w3id.org/pmd/co/`, IDs `PMD_00XXXXX`. BFO-aligned, reuses RO/IAO/OBI/UO/ChEBI.

## Repository layout (src/ontology/)

- `pmdco-edit.owl` — **only imports modules. No content.** All edits happen in modules.
- `components/pmdco-*.owl` — the domain modules: materials, qualities, manufacturing, characterization, datatransformation, devices, microstructure, shared, axioms-shared. No formal boundary rules yet; pick the module matching the domain.
- `pmdco-idranges.owl` — ID ranges per editor.
- `pmdco.Makefile` — project-specific Makefile customization (read it before inventing targets).
- `imports/*_import.owl` — generated slim imports. Do not edit.
- Generated: `pmdco.owl`, `pmdco-minimal.owl`, `build/`, `patterns/autoshapes/`. **Never edit generated files — regenerate with make.**
- All source files are **OWL functional syntax** (`Prefix(...)`, `SubClassOf(...)`, `AnnotationAssertion(...)`). Not RDF/XML, not Manchester syntax.

## ID assignment

Every editor has their own ID range defined in `pmdco-idranges.owl`. New ID = **max of your range + 1**. Never reuse an existing ID. Never change an IRI of an existing class (see deprecation).

## Rector normalization (hierarchy rules)

Per Rector's implementation normalization: **avoid directly asserted polyhierarchies.**

- Every class has exactly **one asserted parent** — the domain-related class (e.g. `chemical property`, `optical property`, `thermal property`). The asserted parent is expressed *inside* the N&S definition (intersection with the bin), following the existing idiom, e.g. `PMD_0080024 ⊑ unclassified property ∩ quality_of some portion_of_matter`.
- All other parents must be **inferred** from the N&S definition by the reasoner.
- The `unclassified property` (PMD_0020353) membership **vanishes**: re-classified classes carry no `unclassified property` parent, asserted or inferred.

### Necessary vs. sufficient conditions (axiom choice)

- `SubClassOf(C X)` expresses a **necessary** condition: every C is an X. Safe default.
- `EquivalentClasses(C X)` expresses **necessary AND sufficient** conditions. The sufficient direction (*every X is a C*) is dangerous — it admits every instance satisfying X, including unintended ones. Use only when sufficiency is genuinely defensible.

### Standard definition pattern for material property classes

```
SubClassOf(C ObjectIntersectionOf(
    <bin>                              # asserted parent, e.g. optical property
    ObjectSomeValuesFrom(<precise-characteristic-property> pmdco:PMD_0000001)  # bearer relation
    ...differentia restrictions...))   # only in already-existing concepts
```

Default to `SubClassOf` (necessary conditions, matching the existing idiom e.g. `PMD_0080024 ⊑ unclassified property ∩ quality_of some portion_of_matter`). Escalate to `EquivalentClasses` only with explicit justification of the sufficient direction.

- Bearer relation: `characteristic of` (`obo:RO_0000052`) some `portion of matter` (`pmdco:PMD_0000001`) — the established idiom in this ontology. Use a **more specific subclass of portion of matter** only when the property clearly applies to that kind only (e.g. solid material).
- For relational properties use `relational property of` (`pmdco:PMD_0025999`) some portion of matter instead. Note it is **not** a subproperty of `characteristic of` (intentional: RO's `quality of` is functional, relational qualities may have multiple bearers).
- Prefer the **most precise subproperty** of `characteristic of` over the general one (all are `⊑ characteristic of` in the imported RO):
  - `quality of` (`obo:RO_0000080`) — default for inhering physical quantities
  - `disposition of` (`obo:RO_0000092`) — potentialities / tendencies
  - `role of` (`obo:RO_0000081`) — roles
  - `function of` (`obo:RO_0000079`) — functions
- **Top-level classification reference: BFO 2.0 decision tree** (https://github.com/mkeet/BFO2DecisionDiagram, `BFO_2_0_decision_tree.xml`). PMDco adds only few concepts on top: `process attribute`, `portion of matter` / `chemical substance`. Key fork for property classes: specifically dependent → *requires further process to be realised?* → yes: realizable entity (situational → role; by evolution/design to realise specific processes → function; else disposition); no: quality (depends on ≥2 non-identical bearers → relational quality).
- **`has realization` (`BFO_0000054`) carries domain `realizable entity`** in the imported BFO: using it makes the class inferred as realizable (disposition/role/function), *not* a quality. This is the ontology's convention for material characteristics: `material ⊑ has characteristic some realizable entity` — characteristics are revealed by their associated process. So pair `has realization some <process>` with `disposition of` (or role/function), never with `quality of`.
- **Bearer granularity**: pick the bearer level at which the phenomenon physically occurs (e.g. optical absorptance belongs to the `surface layer (fiat object part)` PMD_0000965, not to the whole material).
- **Capabilities** (e.g. `radiation absorption capability`): keep out of axioms for now — they are not stable concepts. Do not anchor definitions to them.
- Bin choice note: quantitative material properties (e.g. hardness) are **not** well-defined mechanical quantities — they are outcomes of defined test procedures — and belong under `characteristic material property` (PMD_0020335), which already carries the necessary condition `characteristic of some material ∪ bearer-with-material-part`.
- **Inference to `property` (PMD_0020265) already works:** `a portions property` (PMD_0023004) is defined as `characteristic of some portion of matter ∪ relational property of some portion of matter` and sits under `property by bearer` (PMD_0023003) `⊑ facetted property` (PMD_0023002) `⊑ property`. Any class with the bearer relation above is inferred into `property` through that chain. Verified on `PMD_0010013` (hardenable).
- When re-parenting an existing class: replace its single asserted parent; keep unrelated existing restriction parents untouched.

### Object property inventory (for writing definitions)

PMDco's own object properties (see `components/pmdco-shared.owl` for full axioms):

| IRI | label | signature |
|---|---|---|
| PMD_0000004 | is subject of | inverse of IAO *is about* |
| PMD_0000009 | has process attribute | BFO process → process attribute |
| PMD_0000069 / PMD_0000070 | has state / is state of | IC (excl. TQC) → TQC, functional inverses |
| PMD_0000154 | is duration of | → BFO temporal interval |
| PMD_0001026 | complies with | IC → ICE |
| PMD_0020127 | refers to | process attribute → SDC |
| PMD_0020321 / PMD_0020322 | is transformed from state / transforms into state | TQC → TQC, transitive |
| PMD_0060001 / PMD_0060002 | represents value of / represented by value | ICE → SDC ∪ process attribute, inverses |
| PMD_0025013 | changes quality | process → quality |
| PMD_0025998 / PMD_0025999 | has relational property / relational property of | IC → relational quality, inverses |
| PMD_0020256/257/324/327 | (differential) numerator/denominator | SubObjectPropertyOf RO_0002328, functional |
| PMD_0000077 | specified by value | |
| PMD_0025006 | process attribute of | |

Imported properties most used in component restrictions: `RO_0002328` functionally related to, `RO_0000086` has quality, `BFO_0000054` has realization, `RO_0000052` characteristic of / `RO_0000053` has characteristic (material properties), `RO_0000080` quality of, `RO_0000081` role of / `RO_0000087` has role, `RO_0009006` assay measures characteristic, `RO_0000092` disposition of / `RO_0000091` has disposition, `RO_0000056/57` participates in / has participant, `RO_0000079` function of, `BFO_0000051` has part, `IAO_0000136` is about, `OBI_0000293/299` has_specified_input/output (process patterns).

## Annotation rules

- **Mandatory**: English `rdfs:label` + definition. Examples (`skos:example`) are nice to have. German label is common for legacy classes.
- Definition is **strict Aristotelian**: genus + differentia. The differentia must be expressed **only with concepts that already exist in the ontology**. If a needed concept is missing, **record it in `src/ontology/missing-terms.md`** (create if absent) for later definition instead of inventing it inline. (Developer-facing file — not in the user-facing `docs/`.)
- The definition predicate in use is `skos:definition` (older axioms use `IAO_0000115`; follow `skos:definition` for new axioms).
- `IAO_0000117` for author, `rdfs:seeAlso` for cross-references.

## Deprecation (never delete, never rename IRIs)

Convention (example: `PMD_0080098` → `PMD_0020102`):

```
AnnotationAssertion(rdfs:label <term> "DEPRECATED <old label>"@en)
AnnotationAssertion(rdfs:seeAlso <term> <substitute-term>)
AnnotationAssertion(owl:deprecated <term> "true"^^xsd:boolean)
AnnotationAssertion(skos:definition <term> "DEPRECATED <old definition>"@en)
```

Full procedure (Protégé deprecation profile, reason lists): `docs/obsolete ontology terms.md`, profile file `src/ontology/PMDco.yaml`.

## Verification

From `src/ontology/`:

- `make test` — full validation suite.
- `make test_fast` — same, without refreshing imports or recreating components.
- `make help` — full command reference (also: target `test` list at the bottom of `Makefile`).
- Project-specific targets in `pmdco.Makefile`: `autoshapes` (delegates to `sh utils/generate-auto-shapes.sh`), `update-ontology-annotations`, `$(ONT)-base.owl`, `$(ONT)-minimal.owl`.

After any hierarchy change, check reasoning results for unexpected inferences before committing.

### Commit rule (mandatory)

Before **every** `git commit`, display the full diff of the staged/changed content (`git diff` / affected blocks) so the user can review it, and ask for confirmation. Do not commit until the user has explicitly confirmed.

## Typical refactors

1. **Re-parent** — change the single asserted parent (domain-related class); see Rector rules above.
2. **Definition cleanup** — rewrite `skos:definition` to strict Aristotelian form; record missing concepts in `src/ontology/missing-terms.md`.

## Inspecting the ontology (tooling notes)

- rdflib 7.x has **no** OWL functional syntax parser. Convert first: `robot convert -i <file>.owl -f ttl -o <out>.ttl` (flag is `-f`, not `-T`), then parse with rdflib (`format='ttl'`).
- ROBOT, Konclude, Dicer, etc. are in the native ODK env — see `SETUP.md`; activate with `source activate-odk-environment.sh`.
- Patterns in `patterns/` are modelling templates (`pattern.md` + `shape-data*.ttl` + auto-generated SHACL). Check them before modelling new constructs.
- Known reasoning pitfall: `docs/caveats.md` (inverse object properties do not point to BNodes).
