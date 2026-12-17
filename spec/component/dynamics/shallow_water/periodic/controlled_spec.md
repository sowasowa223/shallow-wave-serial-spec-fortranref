# Controlled Spec: doubly periodic neighbor indices (component spec)

[日本語](controlled_spec.ja.md) · English

## 0. Meta information
- `spec_id`: `periodic`
- `spec_version`: `0.2.0`
- `status`: `controlled_draft`
- `spec_kind`: `component`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. Responsibility and scope
This `component` defines the doubly periodic boundary of a uniform `nx` × `ny` grid by publishing, for every column and row, the index of its east, west, north and south neighbor. Every other component reaches a neighbor only through these tables, so the boundary treatment can be replaced by replacing this component. It does not read or write any field, and there are no halo cells (`spec/CONVENTIONS.md` §3).

## 2. Input/output contract
The inputs are the extents `nx` and `ny`. The outputs are the integer tables `ie`, `iw` (length `nx`), `jn`, `js` (length `ny`) and `guard_pass` (§4).

**Published signature.** The published arguments are exactly, in this order: `nx`, `ny`, `ie`, `iw`, `jn`, `js`, `guard_pass` (§5.1).

## 3. Operation definition
The published operation is `periodic__neighbors`. With `mod(a, b)` the non-negative remainder,
$$
ie(i)=\mathrm{mod}(i, nx)+1,\qquad iw(i)=\mathrm{mod}(i+nx-2, nx)+1,\qquad i=1..nx
$$
$$
jn(j)=\mathrm{mod}(j, ny)+1,\qquad js(j)=\mathrm{mod}(j+ny-2, ny)+1,\qquad j=1..ny
$$
so `ie(nx)=1`, `iw(1)=nx`, `jn(ny)=1`, `js(1)=ny`, and every other entry is the adjacent index.

## 4. Failure conditions and constraints
`nx<3` or `ny<3` is invalid input: `guard_pass` is false. Three points per direction is the smallest grid on which the east and west (north and south) neighbors of a cell are distinct cells other than itself.

## 5. Public API and compatibility
The only published operation is `periodic__neighbors`. Any change to §5.1 is released under a new `MINOR` version (`spec/CONVENTIONS.md` §5).

### 5.1 Canonical interface block
```yaml
module_parameters: []
types: []
procedures:
- kind: subroutine
  name: periodic__neighbors
  args:
  - {name: nx, rank: 0, intent: in, spec: {type: integer}}
  - {name: ny, rank: 0, intent: in, spec: {type: integer}}
  - {name: ie, rank: 1, intent: out, spec: {type: integer}, dims: [nx]}
  - {name: iw, rank: 1, intent: out, spec: {type: integer}, dims: [nx]}
  - {name: jn, rank: 1, intent: out, spec: {type: integer}, dims: [ny]}
  - {name: js, rank: 1, intent: out, spec: {type: integer}, dims: [ny]}
  - {name: guard_pass, rank: 0, intent: out, spec: {type: logical}}
```

## 6. Prohibitions
Forbid halo or ghost cells, copies of fields, and any boundary other than the periodic mapping of §3. Forbid computing a neighbor inside another component by its own modulo arithmetic instead of these tables.

## 7. Traceability
The executable records `boundary_id=periodic` and `boundary_version` (this version) in its output (problem `pulse` §7).

## 8. Tests reference
`tests.md` in this directory, `test_profile_version` `0.2.0`.
