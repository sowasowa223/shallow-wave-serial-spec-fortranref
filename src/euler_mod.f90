!> Component euler 0.2.0: forward Euler time update.
!> spec/component/dynamics/shallow_water/euler/controlled_spec.md
module euler_mod
  use, intrinsic :: iso_fortran_env, only: real64
  implicit none
  private
  integer, parameter, public :: dp = real64
  public :: euler__advance

contains

  subroutine euler__advance(nx, ny, dt, h, u, v, rh, ru, rv, h_new, u_new, v_new, guard_pass)
    integer, intent(in) :: nx
    integer, intent(in) :: ny
    real(dp), intent(in) :: dt
    real(dp), intent(in) :: h(nx, ny)
    real(dp), intent(in) :: u(nx, ny)
    real(dp), intent(in) :: v(nx, ny)
    real(dp), intent(in) :: rh(nx, ny)
    real(dp), intent(in) :: ru(nx, ny)
    real(dp), intent(in) :: rv(nx, ny)
    real(dp), intent(out) :: h_new(nx, ny)
    real(dp), intent(out) :: u_new(nx, ny)
    real(dp), intent(out) :: v_new(nx, ny)
    logical, intent(out) :: guard_pass

    guard_pass = (nx >= 1 .and. ny >= 1 .and. dt > 0.0_dp)
    if (.not. guard_pass) return

    h_new = h + dt * rh
    u_new = u + dt * ru
    v_new = v + dt * rv
  end subroutine euler__advance

end module euler_mod
