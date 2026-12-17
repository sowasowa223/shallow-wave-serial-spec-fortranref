!> spec/component/dynamics/shallow_water/centered2/tests.md (centered2_l0 0.2.0)
program test_centered2
  use centered2_mod, only: dp, centered2__advect
  use expected_centered2
  use testlib
  implicit none
  real(dp), parameter :: atol = 1e-12_dp, rtol = 1e-13_dp
  integer, parameter :: ie0(4) = [2, 3, 4, 1], iw0(4) = [4, 1, 2, 3], jn0(3) = [2, 3, 1], js0(3) = [3, 1, 2]
  real(dp) :: q(4, 3), u(4, 3), v(4, 3), a(4, 3)
  real(dp) :: q2(2, 3), a2(2, 3)
  integer :: ie(4), iw(4), jn(3), js(3)
  logical :: ok

  ! Inputs of l0_mixed as printed in tests.md (authoritative).
  q = adv_inputs_q
  u = adv_inputs_u
  v = adv_inputs_v
  ie = ie0; iw = iw0; jn = jn0; js = js0

  a = -999.0_dp
  call centered2__advect(4, 3, 2.0_dp, 4.0_dp, ie, iw, jn, js, u, v, q, a, ok)
  call check('l0_mixed_formula_pass', ok .and. all_close(a, centered2_mixed_a, atol, rtol))
  call check('l0_inputs_intact_pass', all(q == adv_inputs_q) .and. all(u == adv_inputs_u) .and. &
             all(v == adv_inputs_v) .and. all(ie == ie0) .and. all(iw == iw0) .and. &
             all(jn == jn0) .and. all(js == js0))

  a = -999.0_dp
  call centered2__advect(4, 3, 2.0_dp, 4.0_dp, ie, iw, jn, js, -adv_inputs_u, -adv_inputs_v, q, a, ok)
  call check('l0_reversed_pass', ok .and. all_close(a, centered2_reversed_a, atol, rtol))

  a = -999.0_dp
  q = 7.0_dp
  call centered2__advect(4, 3, 2.0_dp, 4.0_dp, ie, iw, jn, js, u, v, q, a, ok)
  call check('l0_uniform_zero_pass', ok .and. all(a == 0.0_dp))
  q = adv_inputs_q

  call centered2__advect(4, 3, 0.0_dp, 4.0_dp, ie, iw, jn, js, u, v, q, a, ok)
  call check('l0_dx0_xfail', .not. ok)
  call centered2__advect(4, 3, 2.0_dp, -4.0_dp, ie, iw, jn, js, u, v, q, a, ok)
  call check('l0_dy_negative_xfail', .not. ok)
  q2 = 1.0_dp
  call centered2__advect(2, 3, 2.0_dp, 4.0_dp, [2, 1], [2, 1], jn0, js0, q2, q2, q2, a2, ok)
  call check('l0_nx2_xfail', .not. ok)
  ie(4) = 5
  call centered2__advect(4, 3, 2.0_dp, 4.0_dp, ie, iw, jn, js, u, v, q, a, ok)
  call check('l0_bad_table_xfail', .not. ok)

  call finish('centered2')
end program test_centered2
