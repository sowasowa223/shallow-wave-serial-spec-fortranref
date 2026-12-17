!> spec/component/dynamics/shallow_water/vorticity/tests.md (vorticity_l0 0.2.0)
program test_vorticity
  use vorticity_mod, only: dp, vorticity__diagnose
  use expected_vorticity
  use testlib
  implicit none
  real(dp), parameter :: atol = 1e-12_dp, rtol = 1e-13_dp
  integer, parameter :: ie(4) = [2, 3, 4, 1], iw(4) = [4, 1, 2, 3], jn(3) = [2, 3, 1], js(3) = [3, 1, 2]
  real(dp) :: s(4, 3), uu(4, 3), vv(4, 3), s2(4, 2)
  logical :: ok

  s = -999.0_dp
  call vorticity__diagnose(4, 3, 2.0_dp, 4.0_dp, ie, iw, jn, js, vort_inputs_u, vort_inputs_v, s, ok)
  call check('l0_shear_formula_pass', ok .and. all_close(s, vort_shear_s, atol, rtol))

  s = -999.0_dp
  uu = 1.5_dp
  vv = -0.5_dp
  call vorticity__diagnose(4, 3, 2.0_dp, 4.0_dp, ie, iw, jn, js, uu, vv, s, ok)
  call check('l0_uniform_zero_pass', ok .and. all(s == 0.0_dp))

  call vorticity__diagnose(4, 3, 2.0_dp, 0.0_dp, ie, iw, jn, js, vort_inputs_u, vort_inputs_v, s, ok)
  call check('l0_dy0_xfail', .not. ok)
  call vorticity__diagnose(4, 2, 2.0_dp, 4.0_dp, ie, iw, [2, 1], [2, 1], vort_inputs_u(:, 1:2), &
                           vort_inputs_v(:, 1:2), s2, ok)
  call check('l0_ny2_xfail', .not. ok)

  call finish('vorticity')
end program test_vorticity
