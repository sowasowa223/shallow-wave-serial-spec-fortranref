!> Component vorticity 0.2.0: centered relative vorticity diagnosis.
!> spec/component/dynamics/shallow_water/vorticity/controlled_spec.md
module vorticity_mod
  use, intrinsic :: iso_fortran_env, only: real64
  implicit none
  private
  integer, parameter, public :: dp = real64
  public :: vorticity__diagnose

contains

  subroutine vorticity__diagnose(nx, ny, dx, dy, ie, iw, jn, js, u, v, s, guard_pass)
    integer, intent(in) :: nx
    integer, intent(in) :: ny
    real(dp), intent(in) :: dx
    real(dp), intent(in) :: dy
    integer, intent(in) :: ie(nx)
    integer, intent(in) :: iw(nx)
    integer, intent(in) :: jn(ny)
    integer, intent(in) :: js(ny)
    real(dp), intent(in) :: u(nx, ny)
    real(dp), intent(in) :: v(nx, ny)
    real(dp), intent(out) :: s(nx, ny)
    logical, intent(out) :: guard_pass
    integer :: i, j

    guard_pass = .false.
    if (nx < 3 .or. ny < 3) return
    if (.not. (dx > 0.0_dp) .or. .not. (dy > 0.0_dp)) return
    if (any(ie < 1) .or. any(ie > nx) .or. any(iw < 1) .or. any(iw > nx)) return
    if (any(jn < 1) .or. any(jn > ny) .or. any(js < 1) .or. any(js > ny)) return
    guard_pass = .true.

    do j = 1, ny
      do i = 1, nx
        s(i, j) = (v(ie(i), j) - v(iw(i), j)) / (2.0_dp * dx) &
                - (u(i, jn(j)) - u(i, js(j))) / (2.0_dp * dy)
      end do
    end do
  end subroutine vorticity__diagnose

end module vorticity_mod
