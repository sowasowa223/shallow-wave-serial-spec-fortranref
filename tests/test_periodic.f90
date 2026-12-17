!> spec/component/dynamics/shallow_water/periodic/tests.md (periodic_l0 0.2.0)
program test_periodic
  use periodic_mod, only: periodic__neighbors
  use expected_periodic
  use testlib
  implicit none
  integer, allocatable :: ie(:), iw(:), jn(:), js(:)
  logical :: ok

  call run(5, 3)
  call check('l0_basic_tables_pass', ok .and. all(ie == periodic_basic_ie) .and. all(iw == periodic_basic_iw) &
             .and. all(jn == periodic_basic_jn) .and. all(js == periodic_basic_js))
  call run(3, 3)
  call check('l0_min_tables_pass', ok .and. all(ie == periodic_min_ie) .and. all(iw == periodic_min_iw) &
             .and. all(jn == periodic_min_jn) .and. all(js == periodic_min_js))
  call run(2, 3)
  call check('l0_small_nx_xfail', .not. ok)
  call run(5, 2)
  call check('l0_small_ny_xfail', .not. ok)
  call finish('periodic')

contains

  subroutine run(nx, ny)
    integer, intent(in) :: nx, ny
    if (allocated(ie)) deallocate(ie, iw, jn, js)
    allocate(ie(nx), iw(nx), jn(ny), js(ny))
    ie = -999; iw = -999; jn = -999; js = -999
    call periodic__neighbors(nx, ny, ie, iw, jn, js, ok)
  end subroutine run

end program test_periodic
