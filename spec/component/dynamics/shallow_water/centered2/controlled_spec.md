# Controlled Spec: second-order centered advection (component spec)

[日本語](controlled_spec.ja.md) · English

## 0. Meta information
- `spec_id`: `centered2`
- `spec_version`: `0.2.0`
- `status`: `controlled_draft`
- `spec_kind`: `component`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. Responsibility and scope
This `component` evaluates the advection term `A(q) = -u ∂q/∂x - v ∂q/∂y` of one scalar field `q` by second-order centered differences, on every interior cell. It is one of the interchangeable spatial operators selected by a `profile`; every spatial operator publishes the same signature (§5.1) under its own name. It computes advection only: pressure gradient, divergence, Coriolis and diffusion belong to `primitive_rhs`. It reaches neighbors only through the tables of `periodic`.

## 2. Input/output contract
Inputs: the extents `nx`, `ny`; the grid spacings `dx`, `dy` [m]; the neighbor tables `ie`, `iw` (length `nx`) and `jn`, `js` (length `ny`) as published by `periodic__neighbors`; the velocities `u`, `v` [m/s] and the advected field `q` (each `nx` × `ny`). Outputs: the advection tendency `a` (`nx` × `ny`, unit of `q` per second) and `guard_pass`.

**Published signature.** The published arguments are exactly, in this order: `nx`, `ny`, `dx`, `dy`, `ie`, `iw`, `jn`, `js`, `u`, `v`, `q`, `a`, `guard_pass` (§5.1). `a` is a separate output array: the operation never reads a cell it has written, and a caller may pass the same array as `q` and as `u` (or `v`).

## 3. Operation definition
The published operation is `centered2__advect`. For every cell `(i, j)`, `i=1..nx`, `j=1..ny`,
$$
a_{i,j}=-u_{i,j}\,\frac{q_{ie(i),j}-q_{iw(i),j}}{2\,dx}-v_{i,j}\,\frac{q_{i,jn(j)}-q_{i,js(j)}}{2\,dy}
$$
Both neighbors of each direction are used whatever the sign of the velocity. For a smooth field the operator is second-order accurate in space.

## 4. Failure conditions and constraints
Invalid input, for which `guard_pass` is false: `nx<3`, `ny<3`, `dx<=0`, `dy<=0`, or any entry of `ie`, `iw` outside `1..nx` or of `jn`, `js` outside `1..ny`. Field values are not checked.

## 5. Public API and compatibility
The only published operation is `centered2__advect`. Any change to §5.1 is released under a new `MINOR` version. Every spatial operator component publishes the same argument list, so that a `profile` can exchange them without changing any caller.

### 5.1 Canonical interface block
```yaml
module_parameters:
- {name: dp, value: float64}
types: []
procedures:
- kind: subroutine
  name: centered2__advect
  args:
  - {name: nx, rank: 0, intent: in, spec: {type: integer}}
  - {name: ny, rank: 0, intent: in, spec: {type: integer}}
  - {name: dx, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: dy, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: ie, rank: 1, intent: in, spec: {type: integer}, dims: [nx]}
  - {name: iw, rank: 1, intent: in, spec: {type: integer}, dims: [nx]}
  - {name: jn, rank: 1, intent: in, spec: {type: integer}, dims: [ny]}
  - {name: js, rank: 1, intent: in, spec: {type: integer}, dims: [ny]}
  - {name: u, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: v, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: q, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: a, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: guard_pass, rank: 0, intent: out, spec: {type: logical}}
```

## 6. Prohibitions
Forbid choosing neighbors by the sign of the velocity, adding numerical diffusion, and any flux or conservative form. Forbid modulo arithmetic on indices in place of the neighbor tables.

## 7. Traceability
The executable records `space_id=centered2` and `space_version` (this version) in its output when the selected profile uses this component (problem `pulse` §7).

## 8. Tests reference
`tests.md` in this directory, `test_profile_version` `0.2.0`.
