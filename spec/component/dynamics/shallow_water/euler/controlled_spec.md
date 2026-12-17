# Controlled Spec: forward Euler time update (component spec)

[日本語](controlled_spec.ja.md) · English

## 0. Meta information
- `spec_id`: `euler`
- `spec_version`: `0.2.0`
- `status`: `controlled_draft`
- `spec_kind`: `component`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. Responsibility and scope
This `component` performs the state update of the first-order forward Euler method for the state `Q = (h, u, v)`, given the right-hand side `R(Qⁿ)` already evaluated at the old state. It is a one-stage time component: its stage protocol (§3) consists of one right-hand-side evaluation, made by the caller, followed by one call of `euler__advance`. It evaluates no right-hand side and applies no boundary.

## 2. Input/output contract
Inputs: `nx`, `ny`; the time step `dt` [s]; the old state `h`, `u`, `v`; its right-hand side `rh`, `ru`, `rv`. Outputs: the new state `h_new`, `u_new`, `v_new` and `guard_pass`. Every field is `nx` × `ny`.

**Published signature.** The published arguments are exactly, in this order: `nx`, `ny`, `dt`, `h`, `u`, `v`, `rh`, `ru`, `rv`, `h_new`, `u_new`, `v_new`, `guard_pass` (§5.1). The outputs are separate arrays from the inputs.

## 3. Operation definition
Stage protocol, for one step from `Qⁿ` to `Qⁿ⁺¹`:
1. the caller evaluates `R⁰ = R(Qⁿ)`;
2. the caller calls `euler__advance` with `Qⁿ` and `R⁰`, which returns, at every cell and for each of `h`, `u`, `v`,
$$
q^{n+1}=q^{n}+\Delta t\,r^{0}
$$

## 4. Failure conditions and constraints
Invalid input, for which `guard_pass` is false: `nx<1`, `ny<1`, `dt<=0`.

## 5. Public API and compatibility
The only published operation is `euler__advance`. Any change to §5.1 or to the stage protocol is released under a new `MINOR` version.

### 5.1 Canonical interface block
```yaml
module_parameters:
- {name: dp, value: float64}
types: []
procedures:
- kind: subroutine
  name: euler__advance
  args:
  - {name: nx, rank: 0, intent: in, spec: {type: integer}}
  - {name: ny, rank: 0, intent: in, spec: {type: integer}}
  - {name: dt, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: h, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: u, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: v, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: rh, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: ru, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: rv, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: h_new, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: u_new, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: v_new, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: guard_pass, rank: 0, intent: out, spec: {type: logical}}
```

## 6. Prohibitions
Forbid evaluating a right-hand side, a spatial operator or a boundary inside this component, and forbid embedding this update inside `primitive_rhs`. Forbid any stability fix (clipping, filtering, step-size control): the update is exactly §3.

## 7. Traceability
The executable records `time_id=euler` and `time_version` (this version) in its output when the selected profile uses this component (problem `pulse` §7).

## 8. Tests reference
`tests.md` in this directory, `test_profile_version` `0.2.0`.
