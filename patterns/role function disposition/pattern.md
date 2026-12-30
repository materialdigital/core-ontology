# Pattern: Co-bearer of contextual roles, designed function and disposition

## Purpose

Show how **one material entity** can bear distinct BFO **roles, a function, and another disposition** when used in two contexts, without implying any automatic role–function correspondence. This is a **usage / ABox pattern** for [PMDco issue #534](https://github.com/materialdigital/core-ontology/issues/534); it does not add or reclassify core ontology classes.

## Description

### The BFO distinction

- **Role (`BFO_0000023`)**: externally/contextually grounded (for example, *used as* a lubricant or quenching medium). A role need not be realized throughout its existence.
- **Disposition (`BFO_0000016`)**: grounded in the physical/chemical makeup of its bearer (here, capacity to transfer heat).
- **Function (`BFO_0000034`)**: a **subclass of disposition**, with the relevant design or evolutionary grounding (here, oil specifically formulated to reduce friction). Do **not** create an additional, redundant *lubricating disposition* individual solely because this function is also a disposition.

### Two contexts, one bearer

The example assumes that `oil_x` is *engineered to lubricate* and is subsequently *reassigned* to another use:

| Context | Contextual role | Physically grounded capacity | Realization |
| --- | --- | --- | --- |
| **t1: wheel turning** | `lubricant_role_01`, typed as PMDco [lubricant role](https://w3id.org/pmd/co/PMD_0025026) | `lubricating_function_01` (BFO function; already a disposition) | During the **bearing-friction/lubrication subprocess** of wheel turning |
| **t2: quenching** | `medium_role_01`, typed as PMDco [medium role](https://w3id.org/pmd/co/PMD_0020114) | `heat_transfer_disposition_01` (BFO disposition) | During the **quenching process** |

**Important nuances:**

1. `has role` (`RO_0000087`), `has function` (`RO_0000085`), and `has disposition` (`RO_0000091`) relate **the same bearer to distinct realizable-entity instances**. The first is not inferred automatically from the second or third, or vice versa. A useful role may require a relevant physical capacity for successful performance without being grounded *as a role* in that capacity.
2. The `lubricating_function_01` remains borne by the oil after the application changes to quenching, **assuming the oil remains materially suitable**. Its presence does *not* imply that this function is realized during quenching. The example asserts **no quenching function**: a new intended use does not by itself establish the design grounding of a function.
3. The ABox asserts `has realization` (`BFO_0000054`) only for capacities/roles assumed to be **actually realized** in the illustrated processes. The oil `participates in` the processes (`RO_0000056`); the roles/function/disposition are *realized in* them. At t1, `bearing_friction_01` (PMDco [friction](https://w3id.org/pmd/co/PMD_0020263)) is a subprocess of `wheel_turning_01` via `has part` (`BFO_0000051`).
4. The processes `occupy temporal region` (`BFO_0000199`) `t1` and `t2` (instances of BFO temporal interval). These represent two **illustrative time contexts**; the file does not encode their numeric dates or strict ordering. In unqualified OWL, `has role` alone is **not time-indexed**: do not infer precise role start/end times or automatic loss of one role when another is assigned. A time-scoped application will need a separate temporal-state/assignment pattern and suitable evidence.
5. The function attribution assumes **evidence of formulation/design**; the graph demonstrates the classification but does not itself document a design record. Real use may alter the oil's structure and capacities; their persistence is only an illustrative assumption, not a universal materials claim.

### Modeling decisions / limitations

- Use **existing** BFO/RO relations and PMDco role classes; do not introduce a PMDco `LubricatingFunction` class in this first pattern.
- The individual `lubricating_function_01` is typed directly as `BFO_0000034` and labeled for readability; `heat_transfer_disposition_01` is a *distinct* capacity typed `BFO_0000016`.
- The `quenching_01` and `wheel_turning_01` processes are generic `BFO_0000015` examples, not claims that PMDco defines classes with those exact names.
- Do **not** add TBox axioms such as *lubricant-role bearer ⊑ bearer of some lubricating function* or the reverse. Such implications would incorrectly generalize from one use case.
- This pattern illustrates a **possible** co-bearer case, not a requirement to model every role, function, or disposition separately. The explicit distinctions are useful when application-specific competency questions need them.

## Visualization

![One oil, two uses: roles, function and heat-transfer disposition](https://raw.githubusercontent.com/materialdigital/core-ontology/refs/heads/main/patterns/role%20function%20disposition/pattern.png)

[Vector version](https://raw.githubusercontent.com/materialdigital/core-ontology/refs/heads/main/patterns/role%20function%20disposition/pattern.svg). Solid arrows represent object properties. The gray BFO category boxes form attached *hats* above illustrative ABox individuals (not `has role`/`has function` edges pointing to the TBox). The oil is `oil_x`. The diagram presents the broader **wheel-turning process (at t1)** for readability; the Turtle records more precise realizations in its **bearing-friction subprocess**. The second application is a **quenching process (at t2)**. This visualization is schematic, and the lack of explicit temporal qualification of `has role` remains a modeling limitation.

## Shapes and example data

- [shape-data.ttl](https://raw.githubusercontent.com/materialdigital/core-ontology/refs/heads/main/patterns/role%20function%20disposition/shape-data.ttl): example ABox.
- No custom `shape.ttl` is proposed at this stage. PMDco's existing pattern CI applies its auto-generated SHACL shapes to this example data.
