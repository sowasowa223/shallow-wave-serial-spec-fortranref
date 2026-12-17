# Controlled Spec: shallow-wave right-hand side in primitive variables (component spec)

[日本語](controlled_spec.ja.md) · English

## 0. Meta information
- `spec_id`: `primitive_rhs`
- `spec_version`: `0.2.0`
- `status`: `controlled_draft`
- `spec_kind`: `component`
- `domain`: `dynamics`
- `family`: `shallow_water`

## 1. Responsibility and scope
This `component` evaluates the time derivatives of the prognostic state `Q = (h, u, v)` of the flat-bottom shallow-wave model in primitive variables, given the advection tendencies already computed by the selected spatial operator. It owns the pressure-gradient, divergence, Coriolis and diffusion terms. It does not compute advection (the spatial component does), does not advance in time (the time component does), and does not apply a boundary (it reaches neighbors through the `periodic` tables).

Physical meaning: `h` [m] is the surface displacement from rest, `depth_ref` (`H`) [m] the constant reference depth, `u`, `v` [m/s] the horizontal velocities. The continuity equation is linearized: its divergence coefficient is `H`, not `H + h`; its advection term is `A(h)`. This is the intended model, not an approximation to be corrected.

## 2. Input/output contract
Inputs: `nx`, `ny`; `dx`, `dy` [m]; `depth_ref` [m], `gravity` [m/s²], `f_cor` [1/s], `nu` [m²/s]; the neighbor tables `ie`, `iw`, `jn`, `js`; the stage state `h` [m], `u`, `v` [m/s]; the advection tendencies `ah` [m/s], `au`, `av` [m/s²] of `h`, `u`, `v` at that same stage state. Outputs: `rh` [m/s], `ru`, `rv` [m/s²] and `guard_pass`. Every field is `nx` × `ny`.

The right-hand side does not depend on time, so no stage time is passed.

**Published signature.** The published arguments are exactly, in this order: `nx`, `ny`, `dx`, `dy`, `depth_ref`, `gravity`, `f_cor`, `nu`, `ie`, `iw`, `jn`, `js`, `h`, `u`, `v`, `ah`, `au`, `av`, `rh`, `ru`, `rv`, `guard_pass` (§5.1).

## 3. Operation definition
The published operation is `primitive_rhs__evaluate`. With the neighbor tables of `periodic`, define for any field `q` at cell `(i, j)`
$$
D_x q=\frac{q_{ie(i),j}-q_{iw(i),j}}{2\,dx},\qquad
D_y q=\frac{q_{i,jn(j)}-q_{i,js(j)}}{2\,dy}
$$
$$
L q=\frac{q_{ie(i),j}-2q_{i,j}+q_{iw(i),j}}{dx^2}+\frac{q_{i,jn(j)}-2q_{i,j}+q_{i,js(j)}}{dy^2}
$$
Then, at every cell,
$$
rh=ah-H\,(D_x u+D_y v)+\nu\,L h
$$
$$
ru=au-g\,D_x h+f\,v+\nu\,L u
$$
$$
rv=av-g\,D_y h-f\,u+\nu\,L v
$$
with `H = depth_ref`, `g = gravity`, `f = f_cor`, `ν = nu`. Every term uses the same stage state.

## 4. Failure conditions and constraints
Invalid input, for which `guard_pass` is false: `nx<3`, `ny<3`, `dx<=0`, `dy<=0`, `depth_ref<=0`, `gravity<=0`, `nu<0`, or any neighbor-table entry out of range (as in `centered2` §4). `f_cor` may take any finite value, including zero and negative values.

## 5. Public API and compatibility
The only published operation is `primitive_rhs__evaluate`. Any change to §5.1 is released under a new `MINOR` version.

### 5.1 Canonical interface block
```yaml
module_parameters:
- {name: dp, value: float64}
types: []
procedures:
- kind: subroutine
  name: primitive_rhs__evaluate
  args:
  - {name: nx, rank: 0, intent: in, spec: {type: integer}}
  - {name: ny, rank: 0, intent: in, spec: {type: integer}}
  - {name: dx, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: dy, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: depth_ref, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: gravity, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: f_cor, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: nu, rank: 0, intent: in, spec: {type: real, kind: dp}}
  - {name: ie, rank: 1, intent: in, spec: {type: integer}, dims: [nx]}
  - {name: iw, rank: 1, intent: in, spec: {type: integer}, dims: [nx]}
  - {name: jn, rank: 1, intent: in, spec: {type: integer}, dims: [ny]}
  - {name: js, rank: 1, intent: in, spec: {type: integer}, dims: [ny]}
  - {name: h, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: u, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: v, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: ah, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: au, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: av, rank: 2, intent: in, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: rh, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: ru, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: rv, rank: 2, intent: out, spec: {type: real, kind: dp}, dims: [nx, ny]}
  - {name: guard_pass, rank: 0, intent: out, spec: {type: logical}}
```

## 6. Prohibitions
- Forbid computing advection here (the `ah`, `au`, `av` inputs are added as given) and forbid calling a spatial component from here.
- Forbid any time update (`Q + dt R`) here: the operation returns derivatives only.
- Forbid `H + h` in the divergence term, a flux form, or an implicit treatment of any term.
- Forbid modifying `h`, `u`, `v` or the advection inputs.

## 7. Traceability
The executable records `rhs_id=primitive_rhs` and `rhs_version` (this version) in its output (problem `pulse` §7).

## 8. Tests reference
`tests.md` in this directory, `test_profile_version` `0.2.0`.
