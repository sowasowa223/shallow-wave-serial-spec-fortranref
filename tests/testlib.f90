!> Minimal assertion helpers for the component tests (CONVENTIONS §6).
module testlib
  use, intrinsic :: iso_fortran_env, only: real64, output_unit
  implicit none
  private
  integer, parameter :: dp = real64
  integer, save :: npass = 0, nfail = 0
  public :: check, close_enough, all_close, finish

contains

  !> Record one named test result.
  subroutine check(name, ok)
    character(len=*), intent(in) :: name
    logical, intent(in) :: ok
    if (ok) then
      npass = npass + 1
      write(output_unit, '(a)') '  PASS ' // name
    else
      nfail = nfail + 1
      write(output_unit, '(a)') '  FAIL ' // name
    end if
  end subroutine check

  !> |q - r| <= atol + rtol |r| elementwise.
  pure logical function all_close(q, r, atol, rtol)
    real(dp), intent(in) :: q(:,:), r(:,:)
    real(dp), intent(in) :: atol, rtol
    all_close = all(abs(q - r) <= atol + rtol * abs(r))
  end function all_close

  pure logical function close_enough(q, r, atol, rtol)
    real(dp), intent(in) :: q, r, atol, rtol
    close_enough = abs(q - r) <= atol + rtol * abs(r)
  end function close_enough

  !> Print the summary and stop with a failing status if any test failed.
  subroutine finish(component)
    character(len=*), intent(in) :: component
    write(output_unit, '(a, i0, a, i0, a)') '  ' // component // ': ', npass, ' passed, ', nfail, ' failed'
    if (nfail > 0) error stop 1
  end subroutine finish

end module testlib
