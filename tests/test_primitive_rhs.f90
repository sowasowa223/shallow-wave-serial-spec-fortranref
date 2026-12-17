!> spec/component/dynamics/shallow_water/primitive_rhs/tests.md (primitive_rhs_l0 0.2.0)
program test_primitive_rhs
  use primitive_rhs_mod, only: dp, primitive_rhs__evaluate
  use expected_primitive_rhs
  use testlib
  implicit none
  real(dp), parameter :: atol = 1e-12_dp, rtol = 1e-13_dp
  integer, parameter :: ie0(4) = [2, 3, 4, 1], iw0(4) = [4, 1, 2, 3], jn0(3) = [2, 3, 1], js0(3) = [3, 1, 2]
  real(dp), parameter :: dx = 2.0_dp, dy = 4.0_dp, depth = 0.5_dp, grav = 10.0_dp, fc = 0.25_dp, nu = 0.1_dp
  real(dp) :: h(4, 3), u(4, 3), v(4, 3), ah(4, 3), au(4, 3), av(4, 3)
  real(dp) :: rh(4, 3), ru(4, 3), rv(4, 3), z(4, 3)
  integer :: ie(4), iw(4), jn(3), js(3)
  logical :: ok

  call set_general()
  call reset_out()
  call primitive_rhs__evaluate(4, 3, dx, dy, depth, grav, fc, nu, ie, iw, jn, js, h, u, v, ah, au, av, &
                               rh, ru, rv, ok)
  call check('l0_general_formula_pass', ok .and. all_close(rh, rhs_general_rh, atol, rtol) .and. &
             all_close(ru, rhs_general_ru, atol, rtol) .and. all_close(rv, rhs_general_rv, atol, rtol))
  call check('l0_inputs_intact_pass', all(h == rhs_inputs_h) .and. all(u == rhs_inputs_u) .and. &
             all(v == rhs_inputs_v) .and. all(ah == rhs_inputs_ah) .and. all(au == rhs_inputs_au) .and. &
             all(av == rhs_inputs_av) .and. all(ie == ie0) .and. all(iw == iw0) .and. &
             all(jn == jn0) .and. all(js == js0))

  call reset_out()
  call primitive_rhs__evaluate(4, 3, dx, dy, depth, grav, -0.25_dp, 0.0_dp, ie, iw, jn, js, h, u, v, &
                               ah, au, av, rh, ru, rv, ok)
  call check('l0_valid_edge_pass', ok .and. all_close(rh, rhs_edge_rh, atol, rtol) .and. &
             all_close(ru, rhs_edge_ru, atol, rtol) .and. all_close(rv, rhs_edge_rv, atol, rtol))

  z = 0.0_dp
  call reset_out()
  call primitive_rhs__evaluate(4, 3, dx, dy, depth, grav, fc, nu, ie, iw, jn, js, z, z, z, z, z, z, &
                               rh, ru, rv, ok)
  call check('l0_rest_zero_pass', ok .and. all(rh == 0.0_dp) .and. all(ru == 0.0_dp) .and. all(rv == 0.0_dp))
  call reset_out()
  call primitive_rhs__evaluate(4, 3, dx, dy, depth, grav, fc, nu, ie, iw, jn, js, z + 0.3_dp, z, z, z, z, z, &
                               rh, ru, rv, ok)
  call check('l0_rest_uniform_pass', ok .and. all(rh == 0.0_dp) .and. all(ru == 0.0_dp) .and. all(rv == 0.0_dp))

  call primitive_rhs__evaluate(4, 3, dx, dy, 0.0_dp, grav, fc, nu, ie, iw, jn, js, h, u, v, ah, au, av, &
                               rh, ru, rv, ok)
  call check('l0_depth0_xfail', .not. ok)
  call primitive_rhs__evaluate(4, 3, dx, dy, depth, -10.0_dp, fc, nu, ie, iw, jn, js, h, u, v, ah, au, av, &
                               rh, ru, rv, ok)
  call check('l0_gravity_negative_xfail', .not. ok)
  call primitive_rhs__evaluate(4, 3, dx, dy, depth, grav, fc, -0.1_dp, ie, iw, jn, js, h, u, v, ah, au, av, &
                               rh, ru, rv, ok)
  call check('l0_nu_negative_xfail', .not. ok)
  call primitive_rhs__evaluate(4, 3, 0.0_dp, dy, depth, grav, fc, nu, ie, iw, jn, js, h, u, v, ah, au, av, &
                               rh, ru, rv, ok)
  call check('l0_dx0_xfail', .not. ok)

  call finish('primitive_rhs')

contains

  subroutine set_general()
    h = rhs_inputs_h; u = rhs_inputs_u; v = rhs_inputs_v
    ah = rhs_inputs_ah; au = rhs_inputs_au; av = rhs_inputs_av
    ie = ie0; iw = iw0; jn = jn0; js = js0
  end subroutine set_general

  subroutine reset_out()
    rh = -999.0_dp; ru = -999.0_dp; rv = -999.0_dp
  end subroutine reset_out

end program test_primitive_rhs
