# Controlled Spec: centered relative vorticity diagnosis (component spec)

[日本語](controlled_spec.ja.md) · English

## 0. Meta information
- `spec_id`: `vorticity`
- `spec_version`: `0.2.0`
- `status`: `controlled_draft`
- `spec_kind`: `component`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. Responsibility and scope
This `component` diagnoses the relative vorticity `s = ∂v/∂x - ∂u/∂y` of a velocity field by second-order centered differences. It is used by every profile in the same way (it is not selected by a profile), and it does not feed back into the dynamics.

## 2. Input/output contract
Inputs: `nx`, `ny`; `dx`, `dy` [m]; the neighbor tables `ie`, `iw`, `jn`, `js`; `u`, `v` [m/s] (`nx` × `ny`). Outputs: `s` [1/s] (`nx` × `ny`) and `guard_pass`.

**Published signature.** The published arguments are exactly, in this order: `nx`, `ny`, `dx`, `dy`, `ie`, `iw`, `jn`, `js`, `u`, `v`, `s`, `guard_pass` (§5.1).

## 3. Operation definition
The published operation is `vorticity__diagnose`. At every cell, with `D_x`, `D_y` as in `primitive_rhs` §3,
$$
s_{i,j}=\frac{v_{ie(i),j}-v_{iw(i),j}}{2\,dx}-\frac{u_{i,jn(j)}-u_{i,js(j)}}{2\,dy}
$$

## 4. Failure conditions and constraints
Invalid input, for which `guard_pass` is false: `nx<3`, `ny<3`, `dx<=0`, `dy<=0`, or any neighbor-table entry out of range.

## 5. Public API and compatibility
The only published operation is `vorticity__diagnose`. Any change to §5.1 is released under a new `MINOR` version.

### 5.1 Canonical interface block
```yaml
module_parameters:
- {name: dp, value: float64}
types: []
procedures:
- kind: subroutine
  name: vorticity__diagnose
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
  - {name: s, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: guard_pass, rank: 0, intent: out, spec: {type: logical}}
```

## 6. Prohibitions
Forbid upwind or one-sided differences here, whatever spatial component the profile selects, and forbid adding `f_cor` (this is relative, not absolute, vorticity).

## 7. Traceability
The executable records `vorticity_id=vorticity` and `vorticity_version` (this version) in its output (problem `pulse` §7).

## 8. Tests reference
`tests.md` in this directory, `test_profile_version` `0.2.0`.
