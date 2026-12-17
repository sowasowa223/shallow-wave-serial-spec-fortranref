!> spec/component/dynamics/shallow_water/euler/tests.md (euler_l0 0.2.0)
program test_euler
  use euler_mod, only: dp, euler__advance
  use expected_euler
  use testlib
  implicit none
  real(dp), parameter :: atol = 1e-15_dp, rtol = 1e-14_dp
  real(dp) :: hn(3, 2), un(3, 2), vn(3, 2)
  real(dp) :: h1(2, 1), u1(2, 1), v1(2, 1), rh1(2, 1), ru1(2, 1), rv1(2, 1), hn1(2, 1), un1(2, 1), vn1(2, 1)
  real(dp) :: e(0, 2), o1(0, 2), o2(0, 2), o3(0, 2)
  logical :: ok

  hn = -999.0_dp; un = -999.0_dp; vn = -999.0_dp
  call euler__advance(3, 2, 1200.0_dp, time_inputs_h, time_inputs_u, time_inputs_v, &
                      time_inputs_rh, time_inputs_ru, time_inputs_rv, hn, un, vn, ok)
  call check('l0_general_update_pass', ok .and. all_close(hn, euler_general_h_new, atol, rtol) .and. &
             all_close(un, euler_general_u_new, atol, rtol) .and. all_close(vn, euler_general_v_new, atol, rtol))

  ! l0_linear: R = lambda Q, lambda = -0.4, dt = 0.5, z = -0.2.
  h1(:, 1) = [1.0_dp, -2.0_dp]; u1(:, 1) = [0.25_dp, 4.0_dp]; v1(:, 1) = [3.0_dp, -0.5_dp]
  rh1(:, 1) = [-0.4_dp, 0.8_dp]; ru1(:, 1) = [-0.1_dp, -1.6_dp]; rv1(:, 1) = [-1.2_dp, 0.2_dp]
  hn1 = -999.0_dp; un1 = -999.0_dp; vn1 = -999.0_dp
  call euler__advance(2, 1, 0.5_dp, h1, u1, v1, rh1, ru1, rv1, hn1, un1, vn1, ok)
  call check('l0_amplification_pass', ok .and. all_close(hn1, 0.8_dp * h1, atol, rtol) .and. &
             all_close(un1, 0.8_dp * u1, atol, rtol) .and. all_close(vn1, 0.8_dp * v1, atol, rtol))

  call euler__advance(3, 2, 0.0_dp, time_inputs_h, time_inputs_u, time_inputs_v, &
                      time_inputs_rh, time_inputs_ru, time_inputs_rv, hn, un, vn, ok)
  call check('l0_dt0_xfail', .not. ok)
  call euler__advance(3, 2, -1200.0_dp, time_inputs_h, time_inputs_u, time_inputs_v, &
                      time_inputs_rh, time_inputs_ru, time_inputs_rv, hn, un, vn, ok)
  call check('l0_dt_negative_xfail', .not. ok)
  call euler__advance(0, 2, 1200.0_dp, e, e, e, e, e, e, o1, o2, o3, ok)
  call check('l0_nx0_xfail', .not. ok)

  call finish('euler')
end program test_euler
